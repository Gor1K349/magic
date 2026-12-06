import copy
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
import base64
import zipfile

spec = importlib.util.spec_from_file_location("reconstruct", Path(__file__).parents[1] / "workshop" / "reconstruct_trace.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def pack(value):
    if isinstance(value, str):
        return {"Type": "string", "Text": value}
    if isinstance(value, dict):
        return {"Type": "table", "Entries": [{"Key": pack(k), "Value": pack(v)} for k, v in value.items()]}
    return value


def packet(index, kind, data, time, actor="Workspace.Characters.Tester"):
    return {"Index": index, "Path": "Service.RE." + kind, "TimeOffset": time,
            "Arguments": {"Count": 2, "Values": [{"Type": "Instance", "Path": pack(actor)}, pack(data)]}}


def fixture():
    character = {"Type": "Instance", "Path": pack("Workspace.Characters.Tester"), "Name": pack("Tester")}
    after = {"Count": 1, "Values": [{"Type": "table", "Entries": [{"Key": pack("Character"), "Value": character}]}]}
    return {"Format": "ZeroJJSIncomingTraceV1", "After": after, "Packets": [
        packet(3, "PARTICLE", {"CANCEL": True, "CANCEL TAG": "ccc"}, 1.2),
        packet(1, "SFX", {"K_NAME": "SFX", "ID": 123, "VOLUME": 3, "SPEED": 2, "START": 1, "END": 500, "UID": "runtime"}, 1),
        packet(2, "PARTICLE", {"K_NAME": "PARTICLE", "TEXTURE": 456, "DURATION": 6, "EMIT COUNT": 10,
                                "PROJECTILE TAG": "Blue", "UID": "runtime", "DONE_FOR": {"<Instance> (Tester)": True}}, 1.005, "Workspace.Bullets.Custom"),
        packet(4, "FX", {1: "Light", 2: "unknown-packed-slot"}, 1.3),
        packet(5, "SFX", {"K_NAME": "SFX", "ID": 999}, 1.4, "Workspace.Characters.SomeoneElse"),
    ]}


class ReconstructionTests(unittest.TestCase):
    def test_selection_retarget_and_source_unchanged(self):
        trace = fixture();before = copy.deepcopy(trace)
        rows, report = module.collect(trace)
        self.assertEqual(trace, before)
        self.assertEqual([r["Packet"] for r in rows], [1, 2, 3])
        self.assertEqual(report["SourceKinds"], {"SFX": 1, "PARTICLE": 2})
        self.assertEqual(rows[1]["Node"]["PROJECTILE TAG"], "")
        self.assertEqual(rows[1]["Node"]["BODY PART"], "HumanoidRootPart")
        self.assertNotIn("UID", rows[1]["Node"])
        self.assertNotIn("DONE_FOR", rows[1]["Node"])
        self.assertEqual(rows[2]["Node"]["K_NAME"], "PARTICLE")
        self.assertEqual(len(report["Excluded"]), 2)

    def test_four_tracks_without_gameplay_nodes(self):
        moveset, report = module.build(fixture())
        self.assertEqual([x["KEY"] for x in moveset], [1, 2, 3, 4])
        self.assertFalse(report["OriginalMovesetRecovered"])
        preview = json.loads(moveset[0]["DATA"])
        self.assertEqual(preview["Line"][0]["DURATION"], 1)
        full = json.loads(moveset[3]["DATA"])
        self.assertEqual([n["K_NAME"] for n in full["Line"]], ["SFX", "PARTICLE", "WAIT", "PARTICLE"])
        self.assertAlmostEqual(full["Line"][2]["TIME"], 0.2)
        self.assertAlmostEqual(full["Line"][0]["END"], 13.4)
        module.validate(moveset)
        bad = copy.deepcopy(moveset)
        bad[0]["DATA"] = module.dumps({"Line": [{"K_NAME": "HITBOX"}], "Req": []})
        with self.assertRaises(ValueError):
            module.validate(bad)

    def test_not_a_moveset_snapshot(self):
        with self.assertRaises(ValueError):
            module.build({"Format": "ZeroJJSWorkshopProbeV1"})

    def test_zstd_code_and_package_roundtrip(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory);trace = root / "trace.json"
            trace.write_text(module.dumps(fixture()), encoding="utf-8")
            code, package, report = module.export(trace, root / "out")
            text = code.read_text(encoding="ascii")
            self.assertTrue(text.startswith("KLUv/"))
            raw = module.Zstd().decompress(base64.b64decode(text, validate=True), report["JSONBytes"])
            module.validate(json.loads(raw))
            self.assertEqual(len(json.loads(raw)), 4)
            self.assertTrue(report["ByteExactRoundtrip"])
            with zipfile.ZipFile(package) as archive:
                self.assertEqual(archive.read(code.name), code.read_bytes())
                self.assertIn("README_RU.txt", archive.namelist())
                self.assertEqual(archive.read("import_part_01.txt"), code.read_bytes())


if __name__ == "__main__":
    unittest.main()
