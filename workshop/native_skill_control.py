"""Build a native SKILL control, not an extraction of a Workshop moveset.

The game's own permitted SKILL implementation supplies gameplay. Whether it
matches the observed custom ability must be checked separately in the game.
"""
import argparse
import base64
import copy
import json
import math
from pathlib import Path
from reconstruct_animations import unpack_snapshot
from reconstruct_trace import Zstd


def module(snapshot, name):
    row = next((x for x in snapshot.get("ModuleData", []) if x.get("Name") == name), None)
    if not row:
        raise ValueError("Missing module data: " + name)
    return unpack_snapshot(row["Value"])


def make_control(snapshot, move="Lapse Blue", hold=5.071309, cooldown=21, keep_alive=6):
    if snapshot.get("Format") != "ZeroJJSSkillBuilderSnapshotV1" or snapshot.get("PlaceId") != 9391468976:
        raise ValueError("Expected a JJS SkillBuilder snapshot")
    if type(snapshot.get("PlaceVersion")) is not int:
        raise ValueError("Snapshot PlaceVersion is required")
    for name, value in (("hold", hold), ("cooldown", cooldown), ("keep_alive", keep_alive)):
        if isinstance(value, bool) or not isinstance(value, (float, int)) or not math.isfinite(value) or value < 0:
            raise ValueError("Invalid " + name)
    if hold <= 0 or keep_alive <= 0:
        raise ValueError("Positive hold and keep_alive required for this control")
    groups = module(snapshot, "ListData").get("MoveList", {})
    allowed = {value for group in groups.values() if isinstance(group, dict)
               for index, value in group.items() if isinstance(index, int) and index > 1 and isinstance(value, str)}
    if move not in allowed:
        raise ValueError("Move is not present in the native MoveList: " + str(move))
    schema = module(snapshot, "SkillDefault").get("LineItems", {})
    fields = schema.get("SKILL", {})
    defaults = {field[1]: copy.deepcopy(field.get(3)) for field in fields.values() if isinstance(field, dict) and 1 in field}
    required = {"MOVE", "SPEED", "CANCEL LAST", "ENABLE VARIANTS", "HOLD FOR", "START"}
    if not required <= defaults.keys() or "WAIT" not in schema:
        raise ValueError("Native SKILL/WAIT schema is not supported")
    output = []
    for key, duration, suffix in ((1, 0, "tap"), (2, hold, "hold")):
        node = dict(defaults, K_NAME="SKILL", MOVE=move, SPEED=1, START=0)
        node["CANCEL LAST"] = False
        node["ENABLE VARIANTS"] = True
        node["HOLD FOR"] = duration
        definition = {"Line": [node, {"K_NAME": "WAIT", "TIME": keep_alive}], "Req": [], "Prop": {"AWK": True}}
        output.append({"K_NAME": "SKILL", "NAME": "Native Blue " + suffix + " control", "KEY": key,
                       "COOLDOWN": cooldown, "ADD": False, "TOOL TIP": "",
                       "DATA": json.dumps(definition, ensure_ascii=False, separators=(",", ":"), allow_nan=False)})
    report = {"Format": "ZeroJJSNativeSkillControlV1", "ControlOnly": True,
              "OriginalMovesetRecovered": False, "OriginalGameplayIdentified": False,
              "PlaceId": snapshot["PlaceId"], "PlaceVersion": snapshot["PlaceVersion"], "Move": move,
              "TapKey": 1, "HoldKey": 2, "HoldFor": hold, "KeepAliveWait": keep_alive,
              "NativeMoveValidatedAgainstSnapshot": True,
              "Purpose": "Check whether an existing native SKILL can provide the observed mouse-guided blue-ball mechanic",
              "Cautions": ["No original damage, hitbox, branch, or projectile values are claimed",
                           "Default native move behavior may differ from the Workshop original",
                           "The terminal WAIT is a control keep-alive, not an inferred original delay",
                           "Use an isolated test Character; this control has no captured custom visuals/animations"]}
    return output, report


def export(snapshot_path, output_path, **kwargs):
    snapshot = json.loads(Path(snapshot_path).read_text(encoding="utf-8"))
    output, report = make_control(snapshot, **kwargs)
    raw = json.dumps(output, ensure_ascii=False, separators=(",", ":"), allow_nan=False).encode()
    zstd = Zstd()
    code = base64.b64encode(zstd.compress(raw)).decode("ascii")
    if zstd.decompress(base64.b64decode(code, validate=True)) != raw:
        raise ValueError("Native code roundtrip failed")
    Path(output_path).write_text(code, encoding="ascii")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot")
    parser.add_argument("output")
    parser.add_argument("--hold", type=float, default=5.071309)
    args = parser.parse_args()
    report = export(args.snapshot, args.output, hold=args.hold)
    print(json.dumps(report, ensure_ascii=False))
