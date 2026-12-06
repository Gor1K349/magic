import copy
import json
from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "workshop"))
from reconstruct_animations import animation_rows, build, catalogs, fade_estimate, unpack_snapshot


def sample(t, p, w, event="heartbeat", playing=True):
    return dict(Time=t, Position=p, Speed=2, Length=8, Looped=False, WeightCurrent=w,
                WeightTarget=1 if playing else 0, IsPlaying=playing, Event=event)


def fixtures():
    play = dict(TrackId=2, PlayId=1, AnimationId="rbxassetid://123", Time=1, Stopped=1.1,
                FinalPosition=3.65, AlreadyPlaying=False,
                Samples=[sample(1, 0, 0, "played"), sample(1.01, 3.45, 0, "deferred-start"),
                         sample(1.06, 3.55, 0.5), sample(1.1, 3.65, 1, "stopped-signal", False),
                         sample(1.15, 3.75, 0.5, playing=False), sample(1.2, 3.85, 0, "ended-signal", False)])
    take = dict(Id=1, Meta=dict(Kind="SKILL", Phase="BASE", Key=1, Name="Test", Cooldown=3), Origin=0.5,
                Duration=2, Rows=[dict(Time=0.5, Order=1, Node=dict(K_NAME="SFX", ID=1, END=500))], Animations=[play])
    session = dict(Format="ZeroJJSSegmentedRecordingV1", PlaceId=9391468976, PlaceVersion=3695, Takes=[take])
    names = {"Type": "table", "Id": 2, "Entries": [{"Key": "Named pose", "Value": "rbxassetid://123"}]}
    response = {"Type": "table", "Id": 1, "Entries": [{"Key": 1, "Value": names}, {"Key": "n", "Value": 1}]}
    snapshot = dict(Format="ZeroJJSSkillBuilderSnapshotV1", PlaceId=9391468976, PlaceVersion=3695,
                    EmoteListResult=dict(FirstType="table", Response=response), ModuleData=[])
    return session, snapshot


class ExportTests(unittest.TestCase):
    def test_verified_name_range_fade_and_preservation(self):
        session, snapshot = fixtures()
        before = copy.deepcopy(session)
        out, report = build(session, snapshot)
        definition = json.loads(out[0]["DATA"])
        anim = next(n for n in definition["Line"] if n["K_NAME"] == "ANIM")
        self.assertEqual(anim["ANIM_USE"], "Named pose")
        self.assertEqual(anim["PREVIEW"], [3.45, 3.65])
        self.assertEqual(anim["FADE IN"], 0.1)
        self.assertEqual(anim["FADE OUT"], 0.1)
        self.assertTrue(definition["Prop"]["AWK"])
        self.assertEqual(session, before)
        self.assertEqual(report["AddedANIM"], 1)
        self.assertFalse(report["GameplayRecovered"])
        self.assertFalse(report["OriginalMovesetRecovered"])
        self.assertLess(definition["Line"][0]["END"], 500)

    def test_unsupported_states_are_reported(self):
        session, snapshot = fixtures()
        native, emotes = catalogs(snapshot, session)
        for field, value in [("Speed", 0), ("Speed", -1), ("Looped", True), ("Speed", 4), ("Position", 7)]:
            take = copy.deepcopy(session["Takes"][0])
            take["Animations"][0]["Samples"][2][field] = value
            rows, report = animation_rows(take, native, emotes)
            self.assertFalse(rows, (field, value))
            self.assertEqual(report[0]["Status"], "omitted")

    def test_no_arbitrary_id_fallback(self):
        session, snapshot = fixtures()
        snapshot["EmoteListResult"] = dict(FirstType="nil")
        with self.assertRaisesRegex(ValueError, "No supported"):
            build(session, snapshot)

    def test_baseline_no_stop_and_initial_only(self):
        session, snapshot = fixtures()
        native, emotes = catalogs(snapshot, session)
        for mutation in (lambda p: p.update(AlreadyPlaying=True), lambda p: p.pop("Stopped"),
                         lambda p: p.update(Samples=p["Samples"][:1])):
            take = copy.deepcopy(session["Takes"][0]);mutation(take["Animations"][0])
            self.assertFalse(animation_rows(take, native, emotes)[0])

    def test_version_slot_and_single_take_validation(self):
        session, snapshot = fixtures()
        changed = copy.deepcopy(snapshot);changed["PlaceVersion"] += 1
        with self.assertRaises(ValueError): build(session, changed)
        changed = copy.deepcopy(session);changed["Takes"] *= 2
        with self.assertRaises(ValueError): build(changed, snapshot)
        changed = copy.deepcopy(session);changed["Takes"][0]["Meta"]["Key"] = True
        with self.assertRaises(ValueError): build(changed, snapshot)

    def test_forward_reference_and_cycle(self):
        raw = dict(Type="table", Id=1, Entries=[dict(Key="alias", Value=dict(Type="table-reference", Id=2)),
              dict(Key="data", Value=dict(Type="table", Id=2, Entries=[dict(Key="self", Value=dict(Type="table-reference", Id=2))]))])
        decoded = unpack_snapshot(raw)
        self.assertIs(decoded["alias"], decoded["data"])
        self.assertIs(decoded["data"]["self"], decoded["data"])

    def test_fade_out_scales_by_stopped_weight(self):
        self.assertEqual(fade_estimate([sample(1, 3, 0.2, playing=False), sample(1.05, 3.1, 0.1, playing=False)], 2, True), 0.1)

    def test_reset_stop_position_uses_last_observation(self):
        session, snapshot = fixtures();session["Takes"][0]["Animations"][0]["FinalPosition"] = 0
        out, _ = build(session, snapshot)
        node = next(n for n in json.loads(out[0]["DATA"])["Line"] if n["K_NAME"] == "ANIM")
        self.assertEqual(node["PREVIEW"][1], 3.55)

    def test_explicit_activation_preserves_relative_frames(self):
        session, snapshot = fixtures()
        take = session["Takes"][0]
        take["Rows"].extend([dict(Time=1, Order=2, Node=dict(K_NAME="VISUAL", EFFECT="Light", TIME=0.1)),
                             dict(Time=1.05, Order=3, Node=dict(K_NAME="PARTICLE", TEXTURE=123))])
        original, _ = build(session, snapshot)
        changed, report = build(session, snapshot, activation_time=1)
        def events(record):
            frame, rows = 0, []
            for node in json.loads(record[0]["DATA"])["Line"]:
                if node["K_NAME"] == "WAIT": frame += round(node["TIME"] * 60)
                else: rows.append((frame, node))
            return rows
        self.assertEqual(events(changed), [(f - 30, n) for f, n in events(original) if f >= 30])
        self.assertEqual(report["TrimmedPrefixCommands"], 1)
        self.assertEqual(report["SourceCommandsPreserved"], 2)
        self.assertEqual(report["FrameShift"], 30)
        self.assertEqual(events(changed)[0][0], 0)

    def test_activation_cannot_cut_into_an_animation(self):
        session, snapshot = fixtures()
        for invalid in (-1, float("inf"), 1.1, True):
            with self.assertRaises(ValueError):
                build(session, snapshot, activation_time=invalid)


if __name__ == "__main__":
    unittest.main()
