"""Convert observed PARTICLE/SFX commands into a partial SkillBuilder demonstration.

Never recreates damage/conditions or guesses the packed FX field order.
Python 3 + a system libzstd are required for export.
"""
from __future__ import annotations

import argparse
import base64
import collections
import copy
import ctypes
import ctypes.util
import hashlib
import json
import math
from pathlib import Path
import zipfile


SFX_FIELDS = set("K_NAME|CANCEL|CLIENT SIDED|END|FADE IN|FADE OUT|GLOBAL|ID|LAST HIT|PROJECTILE TAG|SPEED|START|VOLUME".split("|"))
PARTICLE_FIELDS = set("K_NAME|ACCELERATION|BODY PART|BRIGHTNESS|CANCEL|CANCEL ON INTERRUPT|CANCEL TAG|CLIENT SIDED|COLOR|DRAG|DURATION|EMISSION DIRECTION|EMIT COUNT|FLIPBOOK FRAMERATE|FLIPBOOK MODE|FLIPBOOK SIZE|LAST HIT|LIFETIME|LIGHT EMISSION|LIGHT INFLUENCE|LOCK TO PART|ORIENTATION TYPE|PART SIZE|POSITION|PROJECTILE TAG|RATE|ROT SPEED|ROTATION|RUN IN SERVER|RUN ON SERVER|SHAPE|SHAPE INOUT|SHAPE PARTIAL|SIZE|SPEED|SPREAD ANGLE|SQUASH|TEXTURE|TRANSPARENCY|ZOFFSET".split("|"))
FIELDS = {"SFX": SFX_FIELDS, "PARTICLE": PARTICLE_FIELDS}


def dumps(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def text(value):
    if isinstance(value, dict) and value.get("Type") == "string" and isinstance(value.get("Text"), str):
        return value["Text"]
    return value


def fields(node):
    if not isinstance(node, dict) or node.get("Type") != "table":
        raise ValueError("Expected a captured table")
    result = {}
    for entry in node["Entries"]:
        key = text(entry["Key"])
        if not isinstance(key, (str, int, float, bool)):
            raise ValueError("Non-scalar key")
        result[key] = entry["Value"]
    return result


def primitive(value):
    value = text(value)
    if value is None or isinstance(value, (str, bool, int)):
        return value
    if isinstance(value, float) and math.isfinite(value):
        return value
    raise ValueError("Unsupported/non-finite property; not converted")


def target_from_trace(trace):
    root = fields(trace["After"]["Values"][0])
    instance = root["Character"]
    return text(instance["Path"]), text(instance["Name"])


def collect(trace):
    if trace.get("Format") != "ZeroJJSIncomingTraceV1":
        raise ValueError("Expected an incoming trace, not a broad object snapshot")
    target, name = target_from_trace(trace)
    report = {"SourcePackets": len(trace["Packets"]), "TargetPath": target,
              "Excluded": [], "Rewrites": [], "SourceKinds": {},
              "RuntimeFieldsRemoved": {}, "ProjectileAssociation": "DONE_FOR name is a heuristic, not ownership proof"}
    rows = []
    kinds = collections.Counter()
    removed = collections.Counter()
    for packet in trace["Packets"]:
        index = packet["Index"]
        kind = packet["Path"].rsplit(".", 1)[-1]
        if kind not in FIELDS:
            report["Excluded"].append({"Packet": index, "Reason": "Packed FX schema not available; not guessed"})
            continue
        try:
            args = packet["Arguments"]["Values"]
            actor = text(args[0]["Path"])
            data = fields(args[1])
            projectile = actor == "Workspace.Bullets.Custom"
            if actor != target:
                done = fields(data.get("DONE_FOR")) if isinstance(data.get("DONE_FOR"), dict) else {}
                if not projectile or done.get(f"<Instance> ({name})") is not True:
                    raise ValueError("Actor is not the recorded player or an associated projectile")
            timestamp = packet["TimeOffset"]
            if not isinstance(timestamp, (int, float)) or not math.isfinite(timestamp) or timestamp < 0:
                raise ValueError("Invalid event time")
            node = {key: primitive(value) for key, value in data.items() if key in FIELDS[kind]}
            for key in data:
                if key not in FIELDS[kind]:
                    removed[str(key)] += 1
            if "K_NAME" not in node and kind == "PARTICLE" and node.get("CANCEL") is True:
                report["Rewrites"].append({"Packet": index, "Field": "K_NAME", "From": None, "To": kind, "Reason": "Cancellation received on PARTICLE channel"})
                node["K_NAME"] = kind
            if node.get("K_NAME") != kind:
                raise ValueError("Channel/node kind mismatch")
            if node.get("PROJECTILE TAG"):
                report["Rewrites"].append({"Packet": index, "Field": "PROJECTILE TAG", "From": node["PROJECTILE TAG"], "To": "", "Reason": "Projectile creation/path is absent; demonstrate on character"})
                node["PROJECTILE TAG"] = ""
            if projectile:
                report["Rewrites"].append({"Packet": index, "Field": "Actor", "From": actor, "To": target, "Reason": "Character-attached demonstration; projectile motion is not reconstructed"})
                if kind == "PARTICLE" and not node.get("CANCEL"):
                    node["BODY PART"] = "HumanoidRootPart"
            if kind == "SFX" and not isinstance(node.get("ID"), (int, float, str)):
                raise ValueError("Sound ID missing")
            if kind == "PARTICLE" and not node.get("CANCEL") and "TEXTURE" not in node:
                raise ValueError("Particle texture missing")
            dumps(node)  # Reject unserializable values before writing any output.
            rows.append({"Packet": index, "Time": float(timestamp), "Node": node})
            kinds[kind] += 1
        except (KeyError, TypeError, ValueError, IndexError) as exc:
            report["Excluded"].append({"Packet": index, "Reason": str(exc)})
    rows.sort(key=lambda row: (row["Time"], row["Packet"]))
    if not rows:
        raise ValueError("No usable particle or sound commands")
    report["SourceKinds"] = dict(kinds)
    report["RuntimeFieldsRemoved"] = dict(removed)
    report["FirstEventTime"] = rows[0]["Time"]
    report["LastEventTime"] = rows[-1]["Time"]
    return rows, report


def timeline(rows, origin, end, *, sounds=True, particles=True, fps=60):
    line, mapping, adjustments = [], [], []
    previous = 0
    for row in rows:
        node = copy.deepcopy(row["Node"])
        if (node["K_NAME"] == "SFX" and not sounds) or (node["K_NAME"] == "PARTICLE" and not particles):
            continue
        frame = max(previous, int(math.floor((row["Time"] - origin) * fps + 0.5)))
        if frame > previous:
            line.append({"K_NAME": "WAIT", "TIME": round((frame - previous) / fps, 6)})
        previous = frame
        if node["K_NAME"] == "SFX":
            # The stream lacks original per-ability lifetime/cancellation context.
            # Bound audio to this observed track + six seconds instead of playing END=500.
            speed = float(node.get("SPEED", 1))
            start = float(node.get("START", 0))
            if speed > 0:
                limit = start + max(0.25, end - row["Time"] + 6) * speed
                original = node.get("END", 500)
                bounded = min(float(original), limit)
                if bounded != original:
                    adjustments.append({"Packet": row["Packet"], "Field": "END", "From": original, "To": round(bounded, 6)})
                    node["END"] = round(bounded, 6)
        line.append(node)
        mapping.append({"LineIndex": len(line), "Packet": row["Packet"], "ObservedTime": row["Time"], "ReplayFrame": frame})
    return {"Req": [], "Line": line, "Prop": {}}, mapping, adjustments


def build(trace):
    rows, report = collect(trace)
    origin, end = rows[0]["Time"], rows[-1]["Time"]
    preview, seen = [], set()
    preview_mapping = []
    for row in rows:
        node = row["Node"]
        if node["K_NAME"] != "PARTICLE" or node.get("CANCEL") or node["TEXTURE"] in seen:
            continue
        seen.add(node["TEXTURE"])
        if preview:
            preview.append({"K_NAME": "WAIT", "TIME": 0.5})
        node = copy.deepcopy(node)
        node["DURATION"] = min(float(node.get("DURATION", 0)), 1)
        preview.append(node)
        preview_mapping.append({"LineIndex": len(preview), "Packet": row["Packet"], "SyntheticTiming": True, "PreviewDurationCappedTo": 1})
        if len(seen) == 3:
            break
    if not preview:
        raise ValueError("No particles for the import smoke test")
    definitions = [("Preview", {"Req": [], "Line": preview, "Prop": {}}, preview_mapping, [], 10,
                    "Three recorded textures. Test this first. No sound or damage.")]
    for name, sounds, particles, tip in [
        ("Captured Particles", False, True, "Recorded particle timeline. Character retarget. No damage."),
        ("Captured Sounds", True, False, "Recorded sounds; bounded playback. No damage."),
        ("Particles + Sounds", True, True, "Partial reconstruction. Packed light/camera FX are omitted."),
    ]:
        data, mapping, adjustments = timeline(rows, origin, end, sounds=sounds, particles=particles)
        definitions.append((name, data, mapping, adjustments, 60, tip))
    moveset, report["Tracks"] = [], []
    for key, (name, data, mapping, adjustments, cooldown, tip) in enumerate(definitions, 1):
        moveset.append({"ADD": False, "NAME": name, "K_NAME": "SKILL", "KEY": key,
                        "COOLDOWN": cooldown, "TOOL TIP": tip, "DATA": dumps(data)})
        report["Tracks"].append({"Name": name, "Key": key, "Nodes": len(data["Line"]),
                                 "SourceMapping": mapping, "AudioAdjustments": adjustments})
    report.update({"Format": "ZeroJJSPartialReconstructionV1", "OriginalMovesetRecovered": False,
                   "OriginalSkillMappingRecovered": False, "TimingGridFPS": 60,
                   "TimingSource": "Client receive timestamps, quantized to nearest 1/60 second",
                   "GameplayNodesAdded": False, "PreviewIsSynthetic": True,
                   "ImportInRobloxVerified": False, "BaseCharacter": "Not encoded in this SkillBuilder format; choose on test Character"})
    validate(moveset)
    return moveset, report


def validate(moveset):
    if not isinstance(moveset, list) or not moveset:
        raise ValueError("Missing Character array")
    for record in moveset:
        if record.get("K_NAME") != "SKILL" or not isinstance(record.get("NAME"), str):
            raise ValueError("Invalid reconstructed Character entry")
        data = json.loads(record["DATA"])
        if not isinstance(data.get("Line"), list) or not isinstance(data.get("Req"), list):
            raise ValueError("Invalid skill definition")
        for node in data["Line"]:
            kind = node.get("K_NAME")
            if kind == "WAIT":
                if not isinstance(node.get("TIME"), (int, float)) or node["TIME"] < 0:
                    raise ValueError("Invalid wait")
            elif kind not in FIELDS or set(node) - FIELDS[kind]:
                raise ValueError("Unknown reconstruction node/fields")
    dumps(moveset)


class Zstd:
    def __init__(self):
        self.lib = ctypes.CDLL(ctypes.util.find_library("zstd") or "libzstd.so.1")
        signatures = {
            "ZSTD_compressBound": ([ctypes.c_size_t], ctypes.c_size_t),
            "ZSTD_compress": ([ctypes.c_void_p, ctypes.c_size_t, ctypes.c_void_p, ctypes.c_size_t, ctypes.c_int], ctypes.c_size_t),
            "ZSTD_decompress": ([ctypes.c_void_p, ctypes.c_size_t, ctypes.c_void_p, ctypes.c_size_t], ctypes.c_size_t),
            "ZSTD_getFrameContentSize": ([ctypes.c_void_p, ctypes.c_size_t], ctypes.c_ulonglong),
            "ZSTD_isError": ([ctypes.c_size_t], ctypes.c_uint),
            "ZSTD_getErrorName": ([ctypes.c_size_t], ctypes.c_char_p),
        }
        for name, (args, result) in signatures.items():
            function = getattr(self.lib, name);function.argtypes = args;function.restype = result

    def check(self, result):
        if self.lib.ZSTD_isError(result):
            raise ValueError(self.lib.ZSTD_getErrorName(result).decode())
        return result

    def compress(self, raw):
        capacity = self.lib.ZSTD_compressBound(len(raw));out = ctypes.create_string_buffer(capacity)
        count = self.check(self.lib.ZSTD_compress(out, capacity, raw, len(raw), 9))
        return out.raw[:count]

    def decompress(self, raw, expected_size=None):
        size = self.lib.ZSTD_getFrameContentSize(raw, len(raw))
        if size >= 2**64 - 2:
            raise ValueError("Zstd frame has unknown/invalid size")
        if expected_size is not None and size != expected_size:
            raise ValueError("Unexpected decompressed size")
        out = ctypes.create_string_buffer(size)
        count = self.check(self.lib.ZSTD_decompress(out, size, raw, len(raw)))
        return out.raw[:count]


def export(trace_path, output):
    trace_path, output = Path(trace_path), Path(output)
    trace = json.loads(trace_path.read_text(encoding="utf-8"))
    moveset, report = build(trace)
    raw = dumps(moveset).encode("utf-8")
    zstd = Zstd();code = base64.b64encode(zstd.compress(raw)).decode("ascii")
    decoded = zstd.decompress(base64.b64decode(code, validate=True), len(raw))
    if decoded != raw:
        raise ValueError("Code roundtrip failed")
    validate(json.loads(decoded))
    output.mkdir(parents=True, exist_ok=True)
    code_path = output / "JJS_Reconstruction_Code.txt"
    code_path.write_text(code, encoding="ascii")
    (output / "reconstruction.json").write_bytes(raw)
    report.update({"SourceSHA256": hashlib.sha256(trace_path.read_bytes()).hexdigest(),
                   "ReconstructionSHA256": hashlib.sha256(raw).hexdigest(), "CodeCharacters": len(code),
                   "JSONBytes": len(raw), "ByteExactRoundtrip": True,
                   "ChunkCharacters": 199999, "InputChunks": math.ceil(len(code) / 199999)})
    (output / "reconstruction_report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    for i in range(report["InputChunks"]):
        (output / f"import_part_{i+1:02d}.txt").write_text(code[i*199999:(i+1)*199999], encoding="ascii")
    readme = f"""ЧАСТИЧНАЯ РЕКОНСТРУКЦИЯ ДЛЯ SKILLBUILDER

Это новый демонстрационный набор из 4 навыков, а не исходный Workshop-мувсет.
1 — Preview: три записанные текстуры частиц, без звука, с пробными задержками.
2 — Captured Particles: записанная дорожка частиц.
3 — Captured Sounds: записанная дорожка звуков.
4 — Particles + Sounds: обе доступные дорожки вместе.

Импорт: создай отдельный тестовый Character в Build Mode, открой Configure /
SkillBuilder, нажми штатный импорт и вставь текст из JJS_Reconstruction_Code.txt.
Код не выполняется в Potassium. В нём {len(code)} символов; полей требуется: {report['InputChunks']}.
Если полей несколько, используй import_part_01.txt, import_part_02.txt по порядку.
Не импортируй поверх своей рабочей сборки. Сначала проверь навык Preview.
После этого сообщи: появились ли 4 навыка и отображаются ли частицы Preview.

Восстановлены команды: {report['SourceKinds']}. Свет, камера, подсветка и прочие
упакованные FX-пакеты исключены: их схему полей нельзя достоверно угадать.
Нет урона, хитбоксов, оригинальных условий, ветвлений, движения снарядов и
достоверного разделения на исходные способности. Времена взяты из получения
пакетов и округлены к 1/60 секунды; повторы сохранены. Снарядные эффекты
перенесены на персонажа по метаданным DONE_FOR; это эвристическая связь.
PROJECTILE TAG очищен, поскольку исходные снаряды здесь не создаются.
Для демонстрации звуки ограничены концом записанной дорожки + 6 секунд.
Подробные преобразования и соответствия пакетам: reconstruction_report.json.

Офлайн-проверки: формат как в предоставленных рабочих кодах, полный JSON,
допустимые WAIT/PARTICLE/SFX и точное Base64/Zstandard декодирование.
Импорт и воспроизведение именно этого набора в Roblox ещё не проверены.
"""
    (output / "README_RU.txt").write_text(readme, encoding="utf-8")
    zip_path = output.parent / "JJS_Reconstruction_Package.zip"
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as archive:
        for path in sorted(output.iterdir()):
            if path.is_file():archive.write(path, path.name)
    return code_path, zip_path, report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace");parser.add_argument("output")
    args = parser.parse_args()
    code, package, report = export(args.trace, args.output)
    print(dumps({"Code": str(code), "Package": str(package), "Characters": report["CodeCharacters"],
                 "ImportedCommands": report["SourceKinds"], "Tracks": [{"Name": t["Name"], "Nodes": t["Nodes"]} for t in report["Tracks"]]}))
