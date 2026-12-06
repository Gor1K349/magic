"""Experimental native ANIM export from a 0.3 timeline and a same-version editor snapshot.

Does not recover server gameplay or emit an arbitrary asset ID as ANIM_USE.
"""
import argparse
import base64
import collections
import copy
import json
import math
import re
import statistics
from pathlib import Path
from reconstruct_trace import Zstd


def finite(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def asset_id(value):
    if isinstance(value, str):
        match = re.fullmatch(r"(?:rbxassetid://)?(\d+)", value)
        return match.group(1) if match else None
    return str(value) if isinstance(value, int) and not isinstance(value, bool) and value > 0 else None


def unpack_snapshot(root):
    """Preserve aliases/cycles including references to a table defined later."""
    nodes, memo, filling, filled = {}, {}, set(), set()

    def index(value):
        if not isinstance(value, dict):
            return
        if value.get("Type") == "table":
            identity = value["Id"]
            if identity in nodes and nodes[identity] is not value:
                raise ValueError("Duplicate snapshot table identity")
            nodes[identity] = value
            memo[identity] = {}
            for entry in value["Entries"]:
                index(entry["Key"])
                index(entry["Value"])
    index(root)

    def decode(value):
        if not isinstance(value, dict):
            return value
        kind = value.get("Type")
        if kind == "nil":
            return None
        if kind not in ("table", "table-reference"):
            return value
        identity = value["Id"]
        if identity not in memo:
            raise ValueError("Missing snapshot table reference")
        if identity in filling or identity in filled:
            return memo[identity]
        filling.add(identity)
        for entry in nodes[identity]["Entries"]:
            key = decode(entry["Key"])
            if isinstance(key, dict):
                raise ValueError("Unsupported table-valued snapshot key")
            memo[identity][key] = decode(entry["Value"])
        filling.remove(identity)
        filled.add(identity)
        return memo[identity]
    return decode(root)


def catalogs(snapshot, session):
    if snapshot.get("Format") != "ZeroJJSSkillBuilderSnapshotV1" or session.get("Format") != "ZeroJJSSegmentedRecordingV1":
        raise ValueError("Expected a SkillBuilder snapshot and a segmented recording")
    for field in ("PlaceId", "PlaceVersion"):
        if snapshot.get(field) is None or snapshot.get(field) != session.get(field):
            raise ValueError("Catalog and recording have different " + field)
    native, emotes = collections.defaultdict(list), collections.defaultdict(list)
    entry = next((x for x in snapshot.get("ModuleData", []) if x.get("Name") == "ListData"), None)
    if entry:
        groups = unpack_snapshot(entry["Value"]).get("AnimList", {})
        for category, group in groups.items():
            if not isinstance(category, int) or isinstance(category, bool) or category < 1 or not isinstance(group, dict):
                continue
            for index, animation in group.items():
                if not isinstance(index, int) or isinstance(index, bool) or index < 1 or not isinstance(animation, dict):
                    continue
                identifier = asset_id(animation.get("AnimationId"))
                if identifier:
                    native[identifier].append([category, index])
    reply = snapshot.get("EmoteListResult", {})
    if reply.get("FirstType") == "table":
        values = unpack_snapshot(reply["Response"])
        for name, value in values.get(1, {}).items():
            identifier = asset_id(value)
            if isinstance(name, str) and name and identifier:
                emotes[identifier].append(name)
    for values in native.values():
        values.sort()
    for values in emotes.values():
        values.sort()
    return native, emotes


def fade_estimate(samples, speed, descending=False):
    """Fit linear weight ramps in animation time, independent of callback jitter."""
    estimates = []
    if any(not finite(s.get("Speed", speed)) or abs(s.get("Speed", speed) - speed) > 1e-6 for s in samples):
        return None
    first_weight = samples[0].get("WeightCurrent") if samples else None
    if descending and (not finite(first_weight) or first_weight <= 0):
        return None
    for before, after in zip(samples, samples[1:]):
        p, q = before.get("Position"), after.get("Position")
        a, b = before.get("WeightCurrent"), after.get("WeightCurrent")
        if not all(finite(x) for x in (p, q, a, b)) or q <= p:
            continue
        delta = a - b if descending else b - a
        if delta <= 1e-6:
            continue
        # A single zero->one jump cannot reveal whether fade-in was instantaneous.
        if not descending and not (0 < a < 1 or 0 < b < 1):
            continue
        duration = (q - p) / speed / delta * (first_weight if descending else 1)
        if finite(duration) and duration >= 0:
            estimates.append(duration)
    return round(statistics.median(estimates), 6) if estimates else None


def animation_rows(take, native, emotes):
    rows, decisions = [], []
    max_order = max((r["Order"] for r in take["Rows"]), default=0)
    for number, play in enumerate(take.get("Animations", []), 1):
        decision = {"Play": number, "TrackId": play.get("TrackId"), "PlayId": play.get("PlayId"),
                    "AnimationId": play.get("AnimationId")}
        decisions.append(decision)

        def skip(reason):
            decision.update(Status="omitted", Reason=reason)

        if play.get("AlreadyPlaying"):
            skip("Already playing at recording start")
            continue
        identifier = asset_id(play.get("AnimationId"))
        uses, names = native.get(identifier, []), emotes.get(identifier, [])
        if uses:
            use = uses[0]
        elif names:
            use = names[0]
        else:
            skip("No verified native index or emote name")
            continue
        samples = play.get("Samples", [])
        stable = [s for s in samples if s.get("Event") != "played" and s.get("IsPlaying") is True]
        if len(stable) < 2:
            skip("Insufficient post-initialisation active observations")
            continue
        if any(not all(finite(s.get(k)) for k in ("Time", "Position", "Speed", "Length")) for s in stable):
            skip("Invalid playback state")
            continue
        speed = stable[0]["Speed"]
        if any(b["Time"] < a["Time"] for a, b in zip(stable, stable[1:])):
            skip("Out-of-order sample timestamps")
            continue
        if speed <= 0 or any(abs(s["Speed"] - speed) > 1e-6 or s.get("Looped") is not False for s in stable):
            skip("Loop, freeze, reverse or speed change needs a different reconstruction")
            continue
        if any(finite(s.get("WeightTarget")) and abs(s["WeightTarget"] - 1) > 0.001 for s in stable):
            skip("Native ANIM has no verified arbitrary weight parameter")
            continue
        if not any(finite(s.get("WeightCurrent")) and s["WeightCurrent"] > 0 for s in stable):
            skip("No nonzero sampled animation contribution")
            continue
        tolerance = max(0.05, speed / 30)
        if any(abs((b["Position"] - a["Position"]) - speed * (b["Time"] - a["Time"])) > tolerance
               for a, b in zip(stable, stable[1:])):
            skip("Mid-play seek or unexplained sample discontinuity")
            continue
        if not finite(play.get("Stopped")):
            skip("Observed play has no verified stop boundary")
            continue
        start = stable[0]["Position"]
        end = play.get("FinalPosition")
        if not finite(end) or end < stable[-1]["Position"] - 1e-5:
            end = stable[-1]["Position"]
            decision["EndpointSource"] = "Last active sample; stop position unavailable/reset"
        else:
            decision["EndpointSource"] = "Stopped signal position"
        length = max(s["Length"] for s in stable)
        if not (0 <= start < end <= length + 1e-5):
            skip("No valid nonempty native preview range")
            continue
        warnings = ["Native priority is not explicitly encoded", "Sampled timeline is quantized to 1/60 second"]
        fade_in = fade_estimate(stable, speed)
        if fade_in is None:
            fade_in = 0
            if stable[0].get("WeightCurrent", 0) < 0.99:
                warnings.append("Fade-in unknown; provisional zero")
        stopped = [s for s in samples if s.get("IsPlaying") is False and s.get("Time", -1) >= play["Stopped"]]
        fade_out = fade_estimate(stopped, speed, True)
        if fade_out is None:
            fade_out = 0
            warnings.append("Fade-out unobserved/interrupted; provisional zero")
        if (end - start) / speed < 1 / 60:
            warnings.append("Active range is shorter than one export frame")
        node = {"K_NAME": "ANIM", "ANIM_USE": copy.deepcopy(use), "PREVIEW": [start, end], "SPEED": speed,
                "LOOPED": False, "FADE IN": fade_in, "FADE OUT": fade_out, "LAST HIT": -1}
        rows.append({"Time": stable[0]["Time"], "Order": max_order + number, "Node": node})
        decision.update(Status="experimental", Use=copy.deepcopy(use), Time=stable[0]["Time"],
                        Preview=[start, end], Speed=speed, FadeIn=fade_in, FadeOut=fade_out, Warnings=warnings)
    return rows, decisions


def build(session, snapshot, take_index=0, activation_time=None):
    native, emotes = catalogs(snapshot, session)
    if len(session.get("Takes", [])) != 1 or take_index != 0:
        raise ValueError("The animation trial requires exactly one labelled take")
    take = session["Takes"][take_index]
    meta = take["Meta"]
    if (not isinstance(meta.get("Key"), int) or isinstance(meta.get("Key"), bool) or meta["Key"] < 1
            or not finite(meta.get("Cooldown")) or meta["Cooldown"] < 0 or not finite(take.get("Duration"))):
        raise ValueError("Invalid labelled slot or recording duration")
    extra, decisions = animation_rows(take, native, emotes)
    if not extra:
        raise ValueError("No supported observed animation range; refusing an effects-only animation test")
    rows = sorted(copy.deepcopy(take["Rows"]) + extra, key=lambda r: (r["Time"], r["Order"]))
    line, previous, bounded = [], 0, 0
    origin = take.get("Origin", rows[0]["Time"])
    frame_shift, removed = 0, []
    if activation_time is not None:
        if not finite(activation_time) or not origin <= activation_time < take["Duration"]:
            raise ValueError("Activation time must be inside the observed recording timeline")
        if activation_time > min(r["Time"] for r in extra):
            raise ValueError("Activation time would remove an observed animation range")
        # Quantize against the original origin, then subtract ONE shared frame
        # offset. Re-quantizing each row at a new origin would alter intervals.
        frame_shift = math.floor((activation_time - origin) * 60 + 0.5)
        removed = [r for r in rows if r["Time"] < activation_time]
        rows = [r for r in rows if r["Time"] >= activation_time]
    for row in rows:
        if not finite(row["Time"]):
            raise ValueError("Invalid row time")
        frame = max(previous, math.floor((row["Time"] - origin) * 60 + 0.5) - frame_shift)
        if frame > previous:
            line.append({"K_NAME": "WAIT", "TIME": (frame - previous) / 60})
        previous = frame
        node = row["Node"]
        if node["K_NAME"] == "SFX":
            speed = float(node.get("SPEED", 1))
            start = float(node.get("START", 0))
            if speed > 0:
                limit = start + max(0.25, take["Duration"] - row["Time"] + 3) * speed
                if float(node.get("END", 500)) > limit:
                    node["END"] = limit
                    bounded += 1
        line.append(node)
    meta = take["Meta"]
    if meta["Kind"] != "SKILL" or meta["Phase"] not in ("BASE", "AWAKE", "BOTH"):
        raise ValueError("This experimental exporter currently accepts only a labelled SKILL take")
    prop = {"AWK": True} if meta["Phase"] == "BASE" else {"AWK2": True} if meta["Phase"] == "AWAKE" else {}
    definition = {"Line": line, "Req": [], "Prop": prop}
    suffix = " | ANIM immediate" if activation_time is not None else " | ANIM test"
    record = {"ADD": False, "NAME": str(meta["Name"]) + suffix, "K_NAME": "SKILL", "KEY": meta["Key"],
              "COOLDOWN": meta["Cooldown"], "TOOL TIP": "", "DATA": json.dumps(definition, ensure_ascii=False, separators=(",", ":"), allow_nan=False)}
    report = {"Format": "ZeroJJSObservedAnimationExportV1", "Experimental": True,
              "OriginalMovesetRecovered": False, "GameplayRecovered": False, "ServerAnimationProgramRecovered": False,
              "PlaceId": session["PlaceId"], "PlaceVersion": session["PlaceVersion"], "SourceTake": take.get("Id"),
              "SourceCommandsTotal": len(take["Rows"]), "SourceCommandsPreserved": len(take["Rows"]) - len(removed),
              "TrimmedPrefixCommands": len(removed), "ActivationTime": activation_time, "FrameShift": frame_shift,
              "TrimmedPrefixKinds": dict(collections.Counter(r["Node"]["K_NAME"] for r in removed)),
              "AddedANIM": len(extra), "AudioEndsBounded": bounded,
              "Kinds": dict(collections.Counter(n["K_NAME"] for n in line)), "Decisions": decisions,
              "Limitations": ["No damage, branches, teleport or projectile reconstruction",
                              "Sampled positive constant-speed ranges only; native execution needs a live check",
                              "Unobserved/unsupported plays are listed, never replaced by guessed asset IDs",
                              "Remaining in-action aura is not separated or reconstructed as an original loop",
                              "Activation origin is explicit; no universal automatic activation detection is claimed"]}
    return [record], report


def export(session_path, snapshot_path, output_path, activation_time=None):
    session = json.loads(Path(session_path).read_text(encoding="utf-8"))
    snapshot = json.loads(Path(snapshot_path).read_text(encoding="utf-8"))
    output, report = build(session, snapshot, activation_time=activation_time)
    raw = json.dumps(output, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode("utf-8")
    zstd = Zstd()
    code = base64.b64encode(zstd.compress(raw)).decode("ascii")
    if zstd.decompress(base64.b64decode(code, validate=True)) != raw:
        raise ValueError("Native code roundtrip failed")
    path = Path(output_path)
    path.write_text(code, encoding="ascii")
    path.with_suffix(".report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2, allow_nan=False), encoding="utf-8")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("session")
    parser.add_argument("snapshot")
    parser.add_argument("output")
    parser.add_argument("--activation-time", type=float, help="Explicit source-clock start; preserve all remaining relative frame times")
    args = parser.parse_args()
    result = export(args.session, args.snapshot, args.output, args.activation_time)
    print(json.dumps({"AddedANIM": result["AddedANIM"], "Kinds": result["Kinds"]}, ensure_ascii=False))
