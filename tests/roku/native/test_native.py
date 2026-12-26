"""Prueba estados, privacidad y recuperación sin Roku ni red."""
from pathlib import Path
import json
import tempfile
import unittest
from unittest.mock import Mock, patch
from xml.etree import ElementTree as ET

import campaign
from ecp import Ecp, local_target, media_fields, parse_xml
from monitor import follow
from provenance import NativeError
from telemetry import parse_line

SAMPLE = b"""<media-player><player state="play"><plugin id="dev" name="private_name"/>
<format audio="aac" container="hls" video="h264" url="https://private.invalid/token"/>
<position>27000 ms</position><duration>100 s</duration><stream url="https://private.invalid/token"/>
</player></media-player>"""


class SimulatedClock:
    def __init__(self):
        self.now = 0

    def __call__(self):
        return self.now

    def sleep(self, value):
        self.now += value

    def waiting(self, sampler, condition, **options):
        return campaign.wait_for(sampler, condition, clock=self, sleep=self.sleep, **options)


class NativeTests(unittest.TestCase):
    def test_media_only_retains_approved_fields(self):
        sample = media_fields(parse_xml(SAMPLE))
        self.assertEqual(sample, {"state": "playing", "audio": "aac", "container": "hls", "video": "h264",
                                  "position_ms": 27000, "duration_ms": 100000, "error_code": None})
        self.assertNotIn("private", json.dumps(sample))

    def test_unbounded_xml_and_unknown_format_not_admitted(self):
        with self.assertRaisesRegex(NativeError, "unsafe_ecp_xml"):
            parse_xml(b'<!DOCTYPE media [<!ENTITY a "fake">]><media/>')
        data = media_fields(parse_xml(b'<player state="error"><format video="https://a.invalid"/><error-code>-5</error-code></player>'))
        self.assertEqual(data["error_code"], -5)
        self.assertIsNone(data["video"])

    def test_lan_only_and_key_allowlist(self):
        for value in ("host", "127.0.0.1", "8.8.8.8", "http://192.168.1.2"):
            with self.assertRaisesRegex(NativeError, "expected_private_ipv4"):
                local_target(value)
        ecp = Ecp("192.168.1.2")
        with patch.object(ecp, "_call") as transport:
            with self.assertRaisesRegex(NativeError, "unapproved_key"):
                ecp.press("Lit_secret")
            transport.assert_not_called()
            ecp.press("Select")
            transport.assert_called_once_with("POST", "/keypress/Select")

    def test_ecp_checks_foreground_and_never_replays_key(self):
        ecp = Mock()
        ecp.active.return_value = {"development_slot": False, "version": None}
        with self.assertRaisesRegex(NativeError, "development_app_not_foreground"):
            campaign.leased_press(ecp, "2.0.52", "Select")
        ecp.press.assert_not_called()
        ecp.active.return_value = {"development_slot": True, "version": "2.0.52"}
        ecp.press.side_effect = NativeError("ecp_transport_unavailable")
        with self.assertRaises(NativeError):
            campaign.leased_press(ecp, "2.0.52", "Select")
        ecp.press.assert_called_once_with("Select")

    def test_condition_wait_recovers_read_and_bounds_timeout(self):
        clock = SimulatedClock()
        traces = iter([NativeError("ecp_http_503"), False, True])
        def sample():
            value = next(traces)
            if isinstance(value, NativeError):
                raise value
            return value
        self.assertIs(clock.waiting(sample, bool), True)
        self.assertEqual(clock(), 1.0)
        with self.assertRaisesRegex(NativeError, "condition_timeout"):
            clock.waiting(lambda: False, bool, timeout=3)

    def test_advancing_position_needs_two_playing_samples(self):
        clock = SimulatedClock()
        frames = iter([{"state": "buffering", "position_ms": 9000},
                       {"state": "playing", "position_ms": 0},
                       {"state": "playing", "position_ms": 650}])
        observed = campaign.position_advances(lambda: next(frames), wait=clock.waiting)
        self.assertEqual(observed["first_ms"], 0)
        self.assertEqual(observed["last"]["position_ms"], 650)

    def test_console_reconstructs_only_safe_values(self):
        row = parse_line('XPR_NATIVE_VARIANT {"phase":"selected","codec":"avc","cause":"compatible",'
                         '"ordinal":1,"attempt":2,"source_index":0,"url":"https://private.invalid"}')
        self.assertEqual(row["phase"], "selected")
        self.assertNotIn("private", json.dumps(row))
        self.assertEqual(parse_line('[XuperVideo] state=error mode=vod errCode= -5 URL https://p.invalid'),
                         {"kind": "player_error", "code": -5})
        self.assertIsNone(parse_line("[XuperOSD] pos=4 cover=https://private.invalid"))
        self.assertIsNone(parse_line('XPR_NATIVE_VARIANT {"phase":[],"codec":"avc"}'))

    def test_native_scenegraph_and_hardware_marks_are_bounded(self):
        row = parse_line('XPR_NATIVE_CAPABILITY {"codec":"hevc","supported":"no","device":"private"}')
        self.assertEqual(row, {"kind": "native_capability", "codec": "hevc", "supported": "no"})
        self.assertEqual(parse_line('XPR_NATIVE_VIDEO {"state":"playing","position_s":13}'),
                         {"kind": "native_video", "state": "playing", "position_s": 13})
        self.assertEqual(parse_line('XPR_NATIVE_ASSERT {"check":"device_variant_gate","outcome":"FAIL"}')["outcome"], "FAIL")

    def test_plan_rejects_passthrough_data(self):
        with tempfile.TemporaryDirectory() as path:
            p = Path(path) / "plan.json"
            p.write_text('{"RO-04":["Select"],"RO-01":[]}')
            self.assertEqual(campaign.load_plan(p)["RO-04"], ["Select"])
            p.write_text('{"RO-04":["http://private.invalid"]}')
            with self.assertRaisesRegex(NativeError, "invalid_key_plan"):
                campaign.load_plan(p)

    def test_monitor_does_not_drive_ui(self):
        clock = SimulatedClock()
        ecp, console = Mock(), Mock()
        ecp.active.return_value = {"development_slot": True, "version": "2.0.52"}
        ecp.media.return_value = media_fields(parse_xml(SAMPLE))
        console.snapshot_since.return_value = ([], [])
        records = []
        result = follow(ecp, console, "2.0.52", 3, clock=clock, sleep=clock.sleep,
                        output=lambda line, **_: records.append(line))
        self.assertEqual(len(result["samples"]), 3)
        ecp.press.assert_not_called()
        ecp.launch.assert_not_called()
        self.assertNotIn("private", json.dumps(records))

    def test_monitor_separates_foreground_and_slot_without_relaunch(self):
        clock = SimulatedClock()
        ecp, console = Mock(), Mock()
        dev = {"development_slot": True, "version": "2.0.54"}
        other = {"development_slot": False, "version": None}
        ecp.active.side_effect = [dev] + [other] * 6 + [dev]
        ecp.has_development_slot.side_effect = [True, True]
        ecp.media.side_effect = NativeError("ecp_http_403")
        console.snapshot_since.return_value = ([], [])
        result = follow(ecp, console, "2.0.54", 8, observe_slot=True, clock=clock,
                        sleep=clock.sleep, output=lambda *_a, **_k: None)
        seen = result["samples"]
        self.assertEqual(seen[0]["player_issue"], "ecp_http_403")
        self.assertEqual(seen[5]["foreground"], "other")
        self.assertEqual(seen[5]["dev_slot"], "listed")
        self.assertEqual(seen[7]["foreground"], "expected")
        ecp.press.assert_not_called()
        ecp.launch.assert_not_called()

    def test_monitor_carries_uncertainty_from_each_endpoint(self):
        clock = SimulatedClock()
        ecp, console = Mock(), Mock()
        ecp.active.side_effect = [NativeError("ecp_transport_unavailable"),
                                  {"development_slot": True, "version": "2.0.52"}]
        ecp.has_development_slot.side_effect = NativeError("ecp_http_403")
        console.snapshot_since.return_value = ([], [])
        seen = follow(ecp, console, "2.0.54", 2, observe_slot=True, clock=clock,
                      sleep=clock.sleep, output=lambda *_a, **_k: None)["samples"]
        self.assertIsNone(seen[0]["expected_app_foreground"])
        self.assertEqual(seen[0]["dev_slot"], "unavailable")
        self.assertEqual(seen[0]["slot_issue"], "ecp_http_403")
        self.assertEqual(seen[1]["foreground"], "different_version")
        ecp.media.assert_not_called()

    def test_active_requires_valid_shape_but_slot_listing_is_independent(self):
        ecp = Ecp("192.168.1.2")
        with patch.object(ecp, "_call", side_effect=[
                b"<error/>", b'<active-app><app id="dev" version="2.0.54"/></active-app>',
                b'<apps><app id="other">Private</app></apps>', b"<error/>"]):
            with self.assertRaisesRegex(NativeError, "unexpected_active_app_response"):
                ecp.active()
            self.assertEqual(ecp.active(), {"development_slot": True, "version": "2.0.54"})
            self.assertFalse(ecp.has_development_slot())
            with self.assertRaisesRegex(NativeError, "unexpected_apps_response"):
                ecp.has_development_slot()

    def test_console_keeps_live_state_format_and_numeric_code_only(self):
        self.assertEqual(parse_line("[XuperPlay] isLive= true fmt= hls codec= private"),
                         {"kind": "live_play_intent", "format": "hls"})
        self.assertEqual(parse_line("[XuperVideo] state=error mode= live errCode= -3 private"),
                         {"kind": "live_player_event", "state": "error", "error_code": -3})
        self.assertEqual(parse_line("[XuperVideo] state=playing mode= live audioFormat= private"),
                         {"kind": "live_player_event", "state": "playing"})

    def test_monitor_abandons_forbidden_queries_without_losing_console(self):
        clock = SimulatedClock()
        ecp, console = Mock(), Mock()
        ecp.active.return_value = {"development_slot": True, "version": "2.0.54"}
        ecp.media.side_effect = NativeError("ecp_http_403")
        ecp.has_development_slot.side_effect = NativeError("ecp_http_403")
        event = {"kind": "runtime_error"}
        timeline = [dict(event, elapsed_ms=250)]
        console.snapshot_since.return_value = ([event], timeline)
        result = follow(ecp, console, "2.0.54", 8, observe_slot=True, clock=clock,
                        sleep=clock.sleep, output=lambda *_a, **_k: None)
        self.assertTrue(result["media_query_stopped_403"])
        self.assertTrue(result["slot_query_stopped_403"])
        ecp.media.assert_called_once()
        ecp.has_development_slot.assert_called_once()
        self.assertEqual(ecp.active.call_count, 8)
        self.assertEqual(result["console_timeline"], timeline)
        self.assertEqual(result["console"], [event])
        console.snapshot_since.assert_called_once()
        console.timed_since.assert_not_called()
        console.since.assert_not_called()
        self.assertEqual(result["playback_windows"], [])

    def test_console_only_does_not_claim_device_or_player_state(self):
        clock = SimulatedClock()
        console = Mock()
        console.snapshot_since.return_value = ([], [])
        result = follow(None, console, "2.0.54", 2, clock=clock, sleep=clock.sleep,
                        output=lambda *_a, **_k: None)
        self.assertTrue(result["console_only"])
        self.assertTrue(all(row["expected_app_foreground"] is None for row in result["samples"]))
        self.assertEqual(result["playback_windows"], [])

    def test_live_profile_parser_omits_urls_and_unowned_state(self):
        row = parse_line('XPR_NATIVE_LIVE {"kind":"download","attempt":2,"elapsed_ms":500,'
                         '"state":"playing","download_status":0,"segment_seq":15,"url":"private"}')
        self.assertEqual(row, {"kind": "live_probe", "event": "download", "attempt": 2,
                               "elapsed_ms": 500, "state": "playing",
                               "download_status": 0, "segment_seq": 15})
        row = parse_line('XPR_NATIVE_LIVE {"kind":"state_mismatch","attempt":1,"elapsed_ms":20,'
                         '"state":"playing","position_s":100}')
        self.assertEqual(set(row), {"kind", "event", "attempt", "elapsed_ms"})
        self.assertIsNone(parse_line('XPR_NATIVE_LIVE {"kind":"state","attempt":true,"elapsed_ms":1}'))

    def test_status_is_not_promoted_without_human_or_machine_evidence(self):
        ecp, console = Mock(), Mock()
        with patch.object(campaign, "automate", return_value=({"playback": True}, [], None)):
            self.assertEqual(campaign.qualify("RO-04", [], ecp, console, "2.0.52",
                                              interactive=False)["status"], "NOT_RUN")
            results = iter(["s", "s", "s", "omitir"])
            row = campaign.qualify("RO-04", ["Select"], ecp, console, "2.0.52",
                                   interactive=True, input_fn=lambda _: next(results))
            self.assertEqual(row["status"], "REVIEW")

    def test_variant_evidence_never_merges_multiple_attempts(self):
        one = {"kind": "hls_decision", "attempt": 2, "source_index": 0,
               "phase": "selected", "codec": "avc", "ordinal": 1}
        self.assertTrue(campaign.unique_decision([one], "selected", "avc"))
        self.assertFalse(campaign.unique_decision([one, dict(one, attempt=3)], "selected", "avc"))
        self.assertFalse(campaign.unique_decision([one, dict(one, source_index=1, phase="discovered")],
                                                   "selected", "avc"))

    def test_junit_separates_review_and_failure(self):
        with tempfile.TemporaryDirectory() as path:
            out = Path(path) / "fresh"
            report = {"cases": [{"case": f"RO-0{i}", "task": "C06", "status": state, "reason": "bounded"}
                               for i, state in enumerate(("PASS", "FAIL", "REVIEW", "NOT_RUN"), 1)]}
            campaign.emit(out, report)
            suite = ET.parse(out / "junit.xml").getroot()
            self.assertEqual((suite.get("tests"), suite.get("failures"), suite.get("skipped")), ("4", "1", "2"))
            with self.assertRaises(FileExistsError):
                campaign.emit(out, report)
