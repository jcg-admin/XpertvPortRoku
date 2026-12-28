"""Proyecta una repetición reportada sin adjudicar aserciones ausentes."""
import sys
from pathlib import Path
import unittest

TOOLS = Path(__file__).resolve().parents[1]
ROOT = TOOLS.parents[1]
sys.path.insert(0, str(TOOLS))
import project_management_native_qualification as native


class WindowsRokuReplayReportTests(unittest.TestCase):
    def test_incomplete_report_is_separate_and_nonadditive(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {"audit_populations": {"kit_executed": 120},
                   "windows_roku_synthetic_media": {"formats_pass": 4}}
        native.apply_windows_roku_replay_report(ROOT, sheets, summary)
        actual = summary["windows_roku_replay_reported"]
        self.assertEqual(actual["pass_reported"], 182)
        self.assertEqual(actual["assertions_not_emitted"], 180)
        self.assertEqual(actual["functional_failures_confirmed"], 0)
        self.assertEqual(actual["assertions_added"], 0)
        self.assertEqual(summary["audit_populations"], {"kit_executed": 120})
        self.assertEqual(summary["windows_roku_synthetic_media"], {"formats_pass": 4})
        self.assertEqual(len(sheets["Traceability Matrix"]["rows"]), 1)

    def test_owner_probe_classifies_missing_controls_as_not_run(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {"audit_populations": {"kit_executed": 120},
                   "windows_roku_synthetic_media": {"formats_pass": 4}}
        native.apply_windows_roku_replay_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_discovery_report(ROOT, sheets, summary)
        probe = summary["windows_scenegraph_discovery"]
        self.assertEqual((probe["historical_pass"], probe["historical_not_run"]), (182, 180))
        self.assertEqual((probe["builtin_group"], probe["custom_discovery"]), ("PASS", "FAIL"))
        self.assertEqual(probe["child_exit"], 0)
        self.assertEqual(probe["exact_internal_cause"], "NOT_CONFIRMED")
        self.assertEqual(summary["windows_roku_replay_reported"]["assertions_added"], 0)
        self.assertEqual(summary["audit_populations"], {"kit_executed": 120})
        self.assertEqual(summary["windows_roku_synthetic_media"], {"formats_pass": 4})
        self.assertEqual(len(sheets["Traceability Matrix"]["rows"]), 2)

    def test_confirmed_pattern_does_not_adjudicate_the_corrective_run(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {}
        native.apply_windows_roku_replay_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_discovery_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_pattern_report(ROOT, sheets, summary)
        fixed = summary["windows_scenegraph_pattern_confirmed"]
        self.assertEqual(fixed["cause"], "WIN32_ABSOLUTE_GLOB_SEPARATOR_INCOMPATIBILITY")
        self.assertEqual(fixed["compatibility_reexecution"], "NOT_RUN")
        self.assertEqual(fixed["historical_not_run"], 180)
        self.assertEqual(summary["windows_roku_replay_reported"]["assertions_added"], 0)
        self.assertEqual(len(sheets["Traceability Matrix"]["rows"]), 3)

    def test_complementary_passes_add_coverage_without_rewriting_original(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {"windows_roku_synthetic_media": {"formats_pass": 4}}
        native.apply_windows_roku_replay_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_discovery_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_pattern_report(ROOT, sheets, summary)
        native.apply_windows_roku_replay_complement(ROOT, sheets, summary)
        coverage = summary["windows_roku_replay_complementary"]
        initial = summary["windows_roku_replay_reported"]
        self.assertEqual((initial["pass_reported"], initial["assertions_not_emitted"]), (182, 180))
        self.assertEqual((coverage["complementary_pass"], coverage["accumulated_distinct"]), (180, 362))
        self.assertFalse(coverage["single_complete_run"])
        self.assertEqual(coverage["adapter_windows_revalidation"], "NOT_RUN")
        self.assertEqual(coverage["successor"], "REVALIDATION_REQUIRED")
        self.assertEqual(summary["windows_roku_synthetic_media"], {"formats_pass": 4})

    def test_versioned_campaign_stays_separate_from_historical_windows(self):
        sheets = {"Traceability Matrix": {"rows": []}}
        summary = {"windows_desktop_automated": {"native_harness_pass": 40}}
        native.apply_windows_roku_replay_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_discovery_report(ROOT, sheets, summary)
        native.apply_windows_scenegraph_pattern_report(ROOT, sheets, summary)
        native.apply_windows_roku_replay_complement(ROOT, sheets, summary)
        native.apply_windows_roku_replay_versioned(ROOT, sheets, summary)
        campaign = summary["windows_roku_replay_versioned"]
        self.assertEqual(campaign["revision"], "92eb592d09440cc8a266228fa9e6197ac5ebc1f8")
        self.assertEqual((campaign["assertions_passed"], campaign["suites_passed"]), (362, 11))
        self.assertTrue(campaign["single_run"])
        self.assertEqual(campaign["physical_roku"], "NOT_RUN")
        self.assertFalse(summary["windows_roku_replay_complementary"]["single_complete_run"])
        self.assertEqual(summary["windows_desktop_automated"]["native_harness_pass"], 40)
