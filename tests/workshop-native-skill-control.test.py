import copy
import json
import sys
from pathlib import Path
import tempfile
import unittest
import base64
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "workshop"))
from native_skill_control import make_control, export
from reconstruct_trace import Zstd


def pack(root):
    serial = 0
    def encode(value):
        nonlocal serial
        if isinstance(value, (dict, list)):
            serial += 1
            entries = value.items() if isinstance(value, dict) else enumerate(value, 1)
            out = {"Type": "table", "Id": serial, "Entries": []}
            out["Entries"] = [{"Key": k, "Value": encode(v)} for k, v in entries]
            return out
        return value
    return encode(root)


def fixture():
    fields = [["MOVE", 3, "Divergent Fist"], ["SPEED", 2, 1], ["CANCEL LAST", 1, False],
              ["ENABLE VARIANTS", 1, True], ["HOLD FOR", 2, 0], ["START", 2, 0]]
    return dict(Format="ZeroJJSSkillBuilderSnapshotV1", PlaceId=9391468976, PlaceVersion=3695,
                ModuleData=[dict(Name="ListData", Value=pack({"MoveList": [[{1: "HONORED ONE"}, "Lapse Blue"]]})),
                            dict(Name="SkillDefault", Value=pack({"LineItems": {"SKILL": fields, "WAIT": [["TIME", 2, 1]]}}))])


class ControlTests(unittest.TestCase):
    def test_two_native_skills_and_no_guessed_combat(self):
        snapshot = fixture();before = copy.deepcopy(snapshot)
        out, report = make_control(snapshot)
        self.assertEqual(snapshot, before)
        self.assertEqual([r["KEY"] for r in out], [1, 2])
        for i, record in enumerate(out):
            d = json.loads(record["DATA"])
            self.assertEqual([n["K_NAME"] for n in d["Line"]], ["SKILL", "WAIT"])
            self.assertEqual(d["Line"][0]["MOVE"], "Lapse Blue")
            self.assertEqual(d["Line"][0]["HOLD FOR"], 0 if i == 0 else 5.071309)
            self.assertTrue(d["Prop"]["AWK"])
            self.assertNotIn("DAMAGE", d["Line"][0])
        self.assertTrue(report["ControlOnly"])
        self.assertFalse(report["OriginalGameplayIdentified"])

    def test_unknown_move_and_invalid_times(self):
        with self.assertRaises(ValueError): make_control(fixture(), move="Invented move")
        for value in (True, -1, float("inf"), 0):
            with self.assertRaises(ValueError): make_control(fixture(), hold=value)

    def test_version_and_missing_schema(self):
        d = fixture();d.pop("PlaceVersion")
        with self.assertRaises(ValueError): make_control(d)
        d = fixture();d["ModuleData"].pop()
        with self.assertRaises(ValueError): make_control(d)

    def test_native_roundtrip(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder);source = root / "snapshot.json";dest = root / "control.txt"
            source.write_text(json.dumps(fixture()))
            report = export(source, dest)
            records = json.loads(Zstd().decompress(base64.b64decode(dest.read_bytes(), validate=True)))
            self.assertEqual(len(records), 2)
            self.assertTrue(report["NativeMoveValidatedAgainstSnapshot"])


if __name__ == "__main__": unittest.main()
