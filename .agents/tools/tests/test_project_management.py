"""Comprueba la conciliación operacional y la proyección exportada."""

import json
import os
import subprocess
import sys
import unittest
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import project_management as management


class ProjectManagementTest(unittest.TestCase):
    """Asegura que la vista no convierta evidencia en aceptación."""

    @classmethod
    def setUpClass(cls):
        cls.model = management.build(management.ROOT)

    def rows(self, sheet):
        """Devuelve la población correspondiente a la hoja."""
        return self.model["sheets"][sheet]["rows"]

    def test_historical_population_and_subset(self):
        summary = self.model["summary"]
        self.assertEqual(summary["tasks"], 108)
        self.assertEqual(summary["dispatches"], 21)
        self.assertEqual(summary["execution_states"], 96)
        self.assertEqual(summary["refinement_overlap"], 32)
        self.assertEqual(summary["evidence_references"], 725)
        documents = self.rows("Document Inventory")
        self.assertEqual(summary["document_count"], len(documents))
        self.assertEqual(summary["management_document_count"],
                         sum(row[0].startswith(management.MANAGEMENT) for row in documents))
        self.assertGreaterEqual(summary["document_count"], 239)

    def test_provenance_is_not_ownership_or_acceptance(self):
        tasks = self.rows("Task Board")
        self.assertEqual(len({row[0] for row in tasks}), len(tasks))
        self.assertEqual({row[3] for row in tasks}, {"XPR-COORD-01"})
        self.assertIn("XPR-WORKER-02", {row[7] for row in tasks})
        self.assertEqual(sum(row[14] == "reviewed_with_residuals" for row in tasks), 8)
        self.assertEqual(sum(row[14] == "dependency_pending" for row in tasks), 0)
        self.assertNotIn("accepted", {row[14] for row in tasks})
        self.assertTrue(all(row[24] == "residuals_pending" for row in tasks
                            if row[14] not in {"pending_review", "qualification_verified", "acceptance_granted"}))
        self.assertEqual({row[12] for row in self.rows("Execution Register")}, {False})

    def test_result_profiles_do_not_sum_overlapping_runs(self):
        self.assertEqual(self.model["summary"]["test_results"], {
            "Roku local": {"PASS": 352},
            "Desktop portable": {"PASS": 70, "FAIL": 1, "NOT_RUN": 42},
            "Windows/net48": {"NOT_RUN": 113},
        })
        self.assertTrue(any(
            "externally replaced path" in row[2] and row[3] == "FAIL"
            for row in self.rows("Test Cases")
        ))

    def test_net48_build_and_execution_are_independent(self):
        report = {
            "net48": {"total": 2, "compiled": 1, "passed": 0, "failed": 0, "not_run": 2},
            "cases": [
                {"net48": "NOT_RUN", "net48_reason": "Unavailable; compiled"},
                {"net48": "NOT_RUN", "net48_reason": "Unavailable; not compiled"},
            ],
        }
        self.assertEqual(management.historical_net48_compilation(report), {0})
        report["net48"]["compiled"] = 2
        with self.assertRaisesRegex(ValueError, "compilation evidence"):
            management.historical_net48_compilation(report)
        columns = self.model["sheets"]["Test Cases"]["headers"]
        compiled = [row for row in self.rows("Test Cases")
                    if row[columns.index("Compilation evidence")] == "compiled"]
        authority = self.model["summary"]["historical_net48_compilation"]
        self.assertEqual(len(compiled), authority["compiled"])
        self.assertEqual({(row[1], row[3], row[13]) for row in compiled},
                         {("Windows/net48", "NOT_RUN", "historical")})

    def test_checked_endpoints_and_coverage_scope(self):
        tasks = {row[0] for row in self.rows("Task Board")}
        requirements = {row[0] for row in self.rows("Candidate Catalog")}
        pbi = {row[0] for row in self.rows("Product Backlog")}
        tests = {row[0] for row in self.rows("Test Cases")}
        actions = {row[0] for row in self.rows("Action Register")}
        paths = {row[2] for row in self.rows("Evidence Register")}
        for start, relation, end, level, _ in self.rows("Traceability Matrix"):
            if relation == "VERIFIES":
                self.assertIn(start, tests)
                self.assertIn(end, requirements)
                self.assertIn(level, {"historical_simulation", "partial_source_double", "portable_direct", "bounded_source_assertion"})
            if relation == "EVIDENCES":
                self.assertIn(start, paths)
                self.assertIn(end, tests | tasks | actions)
            if relation == "REALIZES":
                self.assertIn(start, tasks | actions)
                self.assertIn(end, pbi)
        coverage = Counter(r[4] for r in self.rows("Coverage Report"))
        self.assertGreaterEqual(coverage["historical_simulation"], 4)
        self.assertGreaterEqual(coverage["candidate_characterization"], 8)
        self.assertNotIn("not_qualified", coverage)
        self.assertEqual(coverage["observed_constraint"], 0)
        self.assertGreaterEqual(len(self.rows("Observed NFR Constraints")), 11)

    def test_complete_current_and_nonadditive_populations(self):
        rows = self.rows("Test Cases")
        current = Counter((r[1], r[3]) for r in rows if r[13] == "current")
        self.assertEqual(current, {("Desktop portable vigente", "PASS"): 78,
                                   ("Roku local vigente", "PASS"): 362})
        overlap = [r for r in rows if r[13] == "overlap_not_additive"]
        self.assertEqual(len(overlap), 178)
        self.assertEqual(len({r[6] for r in overlap}), 178)
        self.assertIn("REC-06", {r[10] for r in rows if r[13] == "current"})
        rtm = {r[0]: r for r in self.rows("Operational RTM")}
        self.assertIn("XPR-PBI-ASIS-D04", rtm["REC-06"][5])
        self.assertIn("XPR-TSK-ASIS-D04-01", rtm["REC-06"][6])
        self.assertTrue(any(r[16] == "XPR-TSK-ASIS-R02-04" for r in overlap))

    def test_operational_adjudication_keeps_history_and_shares_linkage_denominator(self):
        op = self.model["summary"]["operational"]
        tasks = self.rows("Task Board")
        self.assertEqual((op["historical"]["review"], op["states"]["review"]), (94, 44))
        self.assertEqual(sum(op["states"].values()), 108)
        self.assertEqual(len(self.rows("State Transitions")), 116)
        self.assertEqual(len([r for r in tasks if r[5] == "review"]), 94)
        pending = sum(r[11] == "not_adjudicated" for r in self.rows("Test Cases"))
        self.assertEqual(pending, 618)
        finding = next(r for r in self.rows("Audit Findings") if r[0] == "TEST-LINKAGE")
        self.assertTrue(finding[3].startswith(f"{pending} sin disposición"))
        self.assertEqual(op["links"]["current_role_counts"]["individual_requirement_verification"], 5)
        self.assertEqual(op["links"]["current_without_individual_requirement"], 435)
        self.assertEqual(op["dependencies"]["mandatory_edges"], 31)
        self.assertEqual(op["dependencies"]["dependent_tasks_affected"], 0)
        self.assertEqual(op["links"]["bounded_characterizations"], 17)
        self.assertEqual(op["links"]["bridge_overlap_review"],
                         {"matched": 94, "existing_responsibility_preserved": 5,
                          "additional_current_executions": 0})
        negative = next(r for r in self.rows("Test Cases") if r[0] == "F04")
        self.assertEqual((negative[3], negative[11]), ("FAIL", "characterization_only"))
        self.assertIsNone(negative[10])
        self.assertTrue(any(r[:3] == ["F04", "CHARACTERIZES", "REC-05"]
                            for r in self.rows("Traceability Matrix")))
        deps = [r for r in self.rows("Dependencies") if r[2] == "required"]
        self.assertEqual(Counter(r[4] for r in deps),
                         {"required_excluded_by_direction": 1, "required_completion_verified": 30})

    def test_scope_links_project_both_ways_without_granting_coverage(self):
        summary = self.model["summary"]["trace_scope"]
        self.assertEqual(summary["campaign_context_cases_reviewed"], 412)
        self.assertEqual(summary["task_rows_with_requirements"], 10)
        board = {r[0]: r for r in self.rows("Task Board")}
        rtm = {r[0]: r for r in self.rows("Operational RTM")}
        for task in board.values():
            if task[22]:
                for req in task[22].split(" | "):
                    self.assertIn(task[0], rtm[req][6].split(" | "))
                    self.assertIn(task[2], rtm[req][5].split(" | "))
        self.assertEqual(self.model["summary"]["requirements_audit"]["original_review_cohort_remaining"],
                         226)

    def test_post_milestone_documentary_and_model_are_separate(self):
        tasks = {r[0]: r for r in self.rows("Task Board")}
        expected = {"D01-03": "accepted", "D02-03": "accepted",
                    "D03-03": "accepted", "R01-04": "accepted",
                    "D04-01": "accepted", "D04-02": "accepted",
                    "D04-03": "accepted", "D05-03": "accepted",
                    "R04-03": "accepted", "R05-04": "accepted",
                    "D04-08": "accepted", "Q02-04": "accepted",
                    "D03-01": "accepted", "R04-01": "accepted", "R04-02": "accepted",
                    "D02-01": "accepted", "R02-01": "accepted",
                    "D01-01": "accepted", "D01-02": "accepted",
                    "D02-02": "accepted", "D03-02": "accepted", "R02-02": "accepted",
                    "R01-01": "accepted", "R01-02": "accepted",
                    "R03-01": "accepted", "R03-02": "accepted",
                    "R05-01": "accepted", "R05-02": "accepted",
                    "R03-04": "accepted"}
        for key, state in expected.items():
            row = tasks[f"XPR-TSK-ASIS-{key}"]
            self.assertEqual((row[5], row[25]), ("review", state))
        accept = self.model["summary"]["coordination_adjudication"]
        self.assertEqual(accept["isolated_model_acceptances"], 7)
        self.assertIsNone(tasks["XPR-TSK-ASIS-Q01-02"][31])
        self.assertEqual(tasks["XPR-TSK-ASIS-Q01-02"][25], "accepted")
        self.assertEqual(tasks["XPR-TSK-ASIS-Q01-02"][28], "documentary_deliverable")
        self.assertEqual(tasks["XPR-TSK-ASIS-D01-03"][28], "documentary_deliverable")
        self.assertEqual(tasks["XPR-TSK-ASIS-R01-04"][28], "isolated_lab")
        self.assertEqual((accept["documentary_acceptances"], accept["product_acceptances"]), (39, 0))
        self.assertEqual({r[0]: r[3] for r in self.rows("Action Register")}["XPR-COORD-OBL-DOC"],
                         "accepted")

    def test_roku_dossiers_close_only_documentary_gates(self):
        board = {row[0]: row for row in self.rows("Task Board")}
        edges = {(row[0], row[1]): row[4] for row in self.rows("Dependencies")}
        prefix = "XPR-TSK-ASIS-"
        for family in ("R01", "R03", "R05"):
            first, second = (prefix + family + suffix for suffix in ("-01", "-02"))
            self.assertEqual(board[first][28], "documentary_deliverable")
            self.assertEqual(board[second][28], "documentary_deliverable")
            self.assertEqual(edges[second, first], "required_completion_verified")
            self.assertEqual(edges[prefix + "C04-01", second], "required_completion_verified")
        for key in ("C02-01", "C03-01"):
            self.assertEqual(board[prefix + key][28], "documentary_deliverable")
            self.assertEqual(edges[prefix + "C04-01", prefix + key], "required_completion_verified")
        self.assertEqual(board[prefix + "C04-01"][28], "documentary_deliverable")
        self.assertEqual(board[prefix + "C04-01"][26], "ledger_verified")
        self.assertEqual(board[prefix + "C05-01"][28], "documentary_deliverable")
        self.assertEqual(board[prefix + "C05-01"][26], "ledger_verified")
        self.assertEqual(board[prefix + "C06-01"][25], "blocked")
        self.assertEqual(self.model["summary"]["c06_entry"], {
            "historical_documentary_pending": [prefix + "C01-01"],
            "expected_original_entries": 91, "inventory_located": False,
            "engineering_admission": "authorized", "operational_required": [prefix + "C05-01"],
            "operational_pending": [], "accepted": False,
        })
        self.assertEqual(self.model["summary"]["c04_preparation"], {
            "gates": 15, "resolved": 15, "pending": [],
            "roku_local_nonadditive_pass": 12,
        })

    def test_audit_populations_and_pbi_do_not_transfer_acceptance(self):
        summary = self.model["summary"]
        self.assertEqual(summary["pbi_status"], {"product": 19, "coordination": 13, "criteria": 45,
            "criteria_met_bounded": 22, "criteria_pending": 23, "coordination_work": 26, "accepted_pbi": 0})
        self.assertEqual(len(self.rows("Task Board")), 108)
        native = self.rows("Native Kit Catalog")
        self.assertEqual(Counter(r[0] for r in native), {"kit_0006_candidate": 120, "historical_only": 5})
        self.assertEqual(sum(r[4] == "same_exact_label_not_equivalence" for r in native), 108)
        self.assertEqual(Counter((r[0], r[5]) for r in native),
                         {("kit_0006_candidate", "PASS"): 120, ("historical_only", "NOT_RUN"): 5})
        self.assertEqual({r[-2] for r in native if r[5] == "PASS"},
                         {"80f98f489d4d5f544c3f0f00db89d6b46dbb03a7dbddb464bad7fa6630cf54c2"})
        self.assertEqual(summary["native_0007"]["components"], {"Bridge": 35, "Installer": 76, "Harness": 9})
        self.assertEqual(summary["native_0007"]["roku_r05_local_pass_separate"], 10)
        self.assertFalse(summary["native_0007"]["native_reexecuted"])
        directed = self.rows("Directed Results")
        legacy = [r for r in directed if r[4] not in {"portal_permanent_control", "network_autonomy_local_scope"}
                  and r[0] != "VOD and SRT HTTP loopback"]
        self.assertEqual(len(legacy), 258)
        self.assertEqual(len(directed), 298)
        self.assertEqual({r[-1] for r in directed}, {"excluded"})
        self.assertEqual(summary["portable_cut"]["roku_r02_replay"], 145)
        self.assertEqual(summary["portable_cut"]["roku_r03_new_scoped_pass"], 8)
        self.assertTrue(all(r[-2] == "NOT_RUN" for r in directed))

    def test_authorized_network_autonomy_is_not_product_acceptance(self):
        from project_management_network_autonomy import KEY, read_authority
        self.assertEqual([r[0] for r in self.rows("High Level Requirements")].count(KEY), 1)
        self.assertNotIn(KEY, {r[0] for r in self.rows("Candidate Catalog")})
        row = next(r for r in self.rows("Operational RTM") if r[0] == KEY)
        self.assertEqual(row[-1], "not_granted")
        self.assertIn("XPR-TSK-ASIS-C06-01", row[6])
        scope = self.model["summary"]["network_autonomy"]
        self.assertEqual((scope["criteria_native_pending"], scope["local_directed_pass"],
                          scope["native"], scope["accepted"]), (5, 18, "NOT_RUN", False))
        with self.assertRaisesRegex(ValueError, "duplicate"):
            read_authority(management.ROOT, {KEY})

    def test_native_d05_acceptance_does_not_accept_acl_or_the_obligation(self):
        state = self.model["summary"]["d05_successor_adjudication"]
        self.assertEqual(state, {"accepted_native": 1, "acl_pending": 1, "obligation_closed": False})
        cases = {row[1]: row[8] for row in self.rows("Evidence Register")
                 if row[9] == "d05_successor_native_result"}
        self.assertEqual(cases, {"abrupt_child_reopen": "accepted_native_windows_ntfs",
                                 "acl_denial": "open_flags_not_recorded"})

    def test_acceptance_views_separate_history_and_requirement_scope(self):
        execution = {r[0]: r for r in self.rows("Execution Register")}
        self.assertFalse(execution["XPR-TSK-ASIS-D05-03"][12])
        self.assertEqual(execution["XPR-TSK-ASIS-D05-03"][-2], "documentary_deliverable")
        findings = {r[0]: r for r in self.rows("Audit Findings") if r[1] == "Requirement test linkage"}
        self.assertEqual(findings["REC-05"][2], "open")
        for req in ("REC-03", "REC-04", "REC-06"):
            self.assertEqual(findings[req][2], "resolved_bounded_linkage")
        self.assertEqual({r[-1] for r in self.rows("Operational RTM")}, {"not_granted"})
        self.assertEqual(sum(r[-1] == "direct_obligation" for r in self.rows("Action Register")), 5)

    def test_distinct_catalog_cases_are_not_counted_with_aggregates(self):
        cases = [r for r in self.rows("Test Cases") if r[1] == "Roku historical simulation"]
        self.assertEqual(len(cases), 9)
        self.assertTrue(all(":" in r[0] and r[7] is None for r in cases))
        self.assertEqual(Counter(r[10] for r in cases), {"REC-01": 4, "REC-02": 5})
        links = {r[0]: r for r in self.rows("Operational RTM")}
        for row in cases:
            self.assertIn(row[0], links[row[10]][8].split(" | "))
        self.assertEqual(len({r[6] for r in cases}), 9)

    def test_replay_preserves_historical_sources_without_adding_results(self):
        current = [r for r in self.rows("Test Cases") if r[13] == "current"]
        latest = self.model["summary"]["latest_product_replay"]
        self.assertEqual(len(current), len({r[-1] for r in current}))
        self.assertEqual({r[-2] for r in current if r[1] == "Desktop portable vigente"}, {latest["revision"]})
        self.assertEqual({r[-2] for r in current if r[1] == "Roku local vigente"},
                         {self.model["summary"]["functional_recheck"]["revision"]})
        self.assertEqual(latest["case_counts"],
                         {"Desktop portable vigente": 78, "Roku local vigente": 362})
        self.assertEqual(latest["additional_cases_counted"], 0)
        self.assertEqual(latest["scope"], "historical_revision_only")
        self.assertFalse(latest["current_sources_qualified"])
        self.assertEqual(len(latest["source_sha256"]), 3)
        self.assertEqual(latest["windows_native"], "NOT_RUN")
        self.assertEqual(self.model["summary"]["coordination_activity_selection"]["activities"], 13)

    def test_portal_continuation_keeps_campaign_and_native_separate(self):
        import project_management_portal as portal
        scope = self.model["summary"]["portal_continuation"]
        self.assertEqual(scope, {"permanent_pass": 21, "historic": 38, "migrated": 3,
                                 "equivalent_prior": 1, "additional_campaign_cases": 0,
                                 "native": "NOT_RUN"})
        rows = [r for r in self.rows("Directed Results") if r[4] == portal.LOCAL]
        self.assertEqual(len(rows), 21)
        self.assertTrue(all(r[-2:] == ["NOT_RUN", "excluded"] for r in rows))
        with self.assertRaisesRegex(ValueError, "Incomplete"):
            portal.current_cases(b"SUITE session-renewal\nFAILURES= 0\n")

    def test_hybrid_separates_loopback_and_native_preparation(self):
        readiness = self.model["summary"]["hybrid_readiness"]
        self.assertEqual(readiness["local_http_integrations"], 3)
        self.assertEqual(readiness["permanent_pass"], 12)
        self.assertEqual({name: (kit["prepared"], kit["executed"])
                          for name, kit in readiness["kits"].items()},
                         {"windows_d05": (2, 0), "roku_lan": (4, 4), "roku_component_lan": (2, 0),
                          "roku_lan_followup": (4, 0),
                          "windows_d05_successor": (2, 2), "windows_d05_acl_flags": (1, 1)})
        self.assertEqual(readiness["kits_not_run"], 2)
        self.assertEqual(readiness["kits"]["roku_lan"]["accepted"], 0)
        self.assertEqual(readiness["kits"]["windows_d05_acl_flags"]["review"], 1)
        self.assertEqual(self.model["summary"]["roku_catalog_recovery"],
                         {"legacy_fail": 12, "local_pass": 37, "transport_pass": 9,
                          "native_accepted": 0})
        self.assertEqual(self.model["summary"]["roku_only_hls"],
                         {"legacy_fail": 2, "local_pass": 35, "native_accepted": 0})
        self.assertEqual(self.model["summary"]["roku_only_candidate"],
                         {"delivered": 5, "physical_not_run": 14, "local_checks": 87, "native_accepted": 0,
                          "physically_installed": 3, "observed_partial": 6})
        self.assertEqual(self.model["summary"]["network_autonomy"]["criteria_native_pending"], 5)
        self.assertEqual(self.model["summary"]["roku_physical_diagnostic"]["cases_open"], 4)
        self.assertEqual(readiness["kits"]["windows_d05"]["reported_review"], 2)
        self.assertEqual(readiness["kits"]["windows_d05"]["adjudicated"], 2)
        self.assertEqual(readiness["kits"]["windows_d05"]["case_disposition"],
                         {"acl_denial": "native_denial_observed_recovery_not_verified",
                          "abrupt_child_reopen": "NOT_RUN"})
        self.assertEqual(sum(r[9] == "native_operator_report" for r in self.rows("Evidence Register")), 1)
        directed = self.rows("Directed Results")
        local_http = [row for row in directed if row[4] == "http_loopback_integration"]
        self.assertEqual(len(local_http), 3)
        self.assertTrue(all(row[-2:] == ["NOT_RUN", "excluded"] for row in local_http))

    def test_roku_catalog_candidate_does_not_inherit_physical_results(self):
        refs = self.rows("References")
        states = {row[1]: row[0].removeprefix("roku_only_product_")
                  for row in refs if row[0] in {"roku_only_product_not_run",
                  "roku_only_product_fail", "roku_only_product_review"}}
        self.assertEqual(set(states), {f"RO-{i:02}" for i in range(1, 19)})
        self.assertEqual(Counter(states.values()), {"not_run": 14, "fail": 2, "review": 2})
        self.assertEqual(states["RO-02"], "review")
        self.assertEqual(states["RO-03"], "review")
        self.assertEqual(sum(row[0] == "roku_only_criterion_blocked" for row in refs), 1)
        self.assertIn(("roku_only_criterion_pass", "RO-01 | package_persists_after_home"),
                      {(row[0], row[1]) for row in refs})
        self.assertIn(("roku_only_criterion_pass", "RO-01 | ecp_reopen_after_home"),
                      {(row[0], row[1]) for row in refs})
        criteria = {(row[0], row[1]) for row in refs}
        self.assertIn(("roku_only_criterion_pass", "RO-02 | session_reuse"), criteria)
        self.assertIn(("roku_only_criterion_pending", "RO-02 | session_renewal"), criteria)
        self.assertIn(("roku_only_criterion_pass", "RO-04 | live_initial_picture_one_channel"), criteria)
        self.assertIn(("roku_only_criterion_pass", "RO-04 | live_initial_audio_one_channel"), criteria)
        self.assertIn(("roku_only_criterion_fail", "RO-04 | live_audiovisual_continuity_black_screen"), criteria)
        self.assertEqual(sum(row[0] == "roku_only_0003_observed_partial" for row in refs), 4)
        current = self.model["summary"]["roku_catalog_candidate"]
        self.assertEqual(current, {"baseline_pass": 362, "physical_not_run": 14,
                                   "version": "2.0.54", "native_accepted": 0,
                                   "physical_fail": 2, "physical_review": 2})

    def test_parallel_lab_is_not_counted_as_product_or_native(self):
        refs = self.rows("References")
        self.assertEqual(sum(row[0] == "roku_0004_lab_ready_not_run" for row in refs), 1)
        self.assertEqual(sum(row[0] == "roku_0004_lab_install_authorized" for row in refs), 1)
        self.assertEqual(sum(row[0] == "roku_lab_reported_startup_failure" for row in refs), 1)
        self.assertEqual(sum(row[0] == "roku_lab_positive_manual_continuity" for row in refs), 1)
        self.assertEqual(sum(row[0] == "roku_lab_console_unavailable" for row in refs), 1)
        self.assertEqual(sum(row[0] == "roku_lab_buffered_without_playing" for row in refs), 1)
        self.assertEqual(self.model["summary"]["parallel_qualification"],
                         {"engineering_profiles_ready": 1, "engineering_native_results": 3,
                          "engineering_install_authorizations": 1, "engineering_native_accepted": 0,
                          "manual_continuity_windows": 1, "console_unavailable_reports": 1})
        deliverables = {row[0]: row[1] for row in self.rows("Deliverables")}
        self.assertEqual(deliverables["XuperTV-Roku-0004-LAB-C06.zip"], "engineering_profile_mixed_physical_observations")
        self.assertEqual(deliverables["XuperTV-Roku-only-candidate-0004.zip"], "installed_physical_fail_open")

    def test_consolidated_package_does_not_inherit_native_results(self):
        self.assertEqual(self.model["summary"]["roku_consolidated_0005"],
                         {"physical_pending": 1, "directed_local_assertions": 167, "native_accepted": 0,
                          "reported_pass": 3, "reported_fail": 5, "reported_not_run": 3, "reported_total": 11})
        self.assertEqual(self.model["summary"]["roku_catalog_candidate"]["physical_not_run"], 14)
        self.assertEqual(self.model["summary"]["functional_recheck"]["roku_regression_pass"], 362)
        self.assertEqual(sum(r[0] == "roku_only_0005_physical_pending" for r in self.rows("References")), 1)

    def test_followup_does_not_promote_native_or_expand_requirement_count(self):
        cases = {r[0]: r for r in self.rows("Test Cases")
                 if r[9] == "coordination_followup"}
        self.assertEqual(Counter(r[3] for r in cases.values()), {"PASS": 7, "NOT_RUN": 2})
        locked = cases["Installer locked stale provisional remains rejected on NTFS"]
        self.assertIsNone(locked[7])
        self.assertTrue(all(r[10] is None for r in cases.values()))
        self.assertEqual(len(self.rows("Coverage Report")), 14)
        actions = {r[0]: r[3] for r in self.rows("Action Register")}
        self.assertEqual(actions["XPR-COORD-OBL-D05"], "qualification")
        self.assertEqual(actions["XPR-COORD-OBL-D02-R02"], "qualification")

    def test_followup_log_requires_one_literal_case_result(self):
        verdict = management.project_management_reproduced.result_in_log
        self.assertEqual(verdict('FAIL {"label":"Wrong epoch"}', "Wrong epoch"), "FAIL")
        for content in ("PASS Other", "PASS Wrong epoch\nFAIL Wrong epoch: details"):
            with self.assertRaisesRegex(ValueError, "one observed"):
                verdict(content, "Wrong epoch")

    def test_reference_validation_rejects_duplicates(self):
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            management.index([{"id": "example"}, {"id": "example"}])

    def test_exported_workbook(self):
        from openpyxl import load_workbook

        override = os.environ.get("XPR_WORKBOOK_PATH")
        if override:
            path = Path(override)
        else:
            directory = TemporaryDirectory(prefix="xpr-workbook-test-")
            self.addCleanup(directory.cleanup)
            build_dir = Path(directory.name)
            model = build_dir / "model.json"
            model.write_text(json.dumps(self.model, ensure_ascii=False), encoding="utf-8")
            path = build_dir / "workbook.xlsx"
            subprocess.run([
                os.environ.get("CODEX_PRIMARY_RUNTIME_NODE", "node"),
                str(management.ROOT / ".agents/tools/project_management_workbook.mjs"),
                str(model), str(path),
            ], check=True, timeout=180)
        with ZipFile(path) as archive:
            self.assertIsNone(archive.testzip())
        with path.open("rb") as stream:
            book = load_workbook(stream)
        self.assertEqual(list(self.model["sheets"]), book.sheetnames)
        self.assertEqual(book["Task Board"]["A6"].value, self.rows("Task Board")[0][0])
        self.assertEqual(len(book["Task Board"].tables), 1)
        self.assertEqual(book["Task Board"].freeze_panes, "A6")
        self.assertEqual(len(book["Test Cases"].data_validations.dataValidation), 1)
        formulas = book["Dashboard"]
        self.assertTrue(formulas["B6"].value.startswith("=COUNTA"))
        self.assertIn('"compiled"', formulas["B34"].value)
        self.assertNotIn('"NOT_RUN"', formulas["B34"].value)
        self.assertIn('"NOT_RUN"', formulas["B33"].value)
        self.assertEqual(len(formulas._charts), 1)
        self.assertEqual(
            {series.val.numRef.f.replace("'", "") for series in formulas._charts[0].series},
            {"Dashboard!$F$6:$F$18", "Dashboard!$G$6:$G$18"},
        )
        for series in formulas._charts[0].series:
            self.assertEqual(len(series.cat.strRef.strCache.pt), 13)
            self.assertEqual(sum(point.v for point in series.val.numRef.numCache.pt), 108)
        with path.open("rb") as stream:
            cached = load_workbook(stream, data_only=True)
        dashboard = cached["Dashboard"]
        self.assertEqual(dashboard["B6"].value, 108)
        self.assertEqual(
            (dashboard["F6"].value, dashboard["G6"].value),
            (94, self.model["summary"]["operational"]["states"].get("review", 0)),
        )
        self.assertEqual([sum(dashboard[f"{col}{i}"].value for i in range(6, 19))
                          for col in ("F", "G")], [108, 108])
        self.assertEqual(dashboard["B34"].value,
                         self.model["summary"]["historical_net48_compilation"]["compiled"])
        self.assertEqual(dashboard["B24"].value, 725)
        self.assertEqual([dashboard[f"B{row}"].value for row in range(29, 34)],
                         [362, 78, 0, 42, 113])
        metrics = {r[0]: r[1] for r in dashboard.iter_rows(min_row=6, max_col=2, values_only=True)}
        self.assertEqual({key: metrics[key] for key in (
            "Desktop histórico PASS", "Desktop histórico FAIL",
            "Roku histórico PASS", "Roku vigente FAIL", "Replay cruzado no aditivo")}, {
            "Desktop histórico PASS": 70, "Desktop histórico FAIL": 1,
            "Roku histórico PASS": 352, "Roku vigente FAIL": 0, "Replay cruzado no aditivo": 178,
        })
        self.assertEqual([metrics[key] for key in ("Tareas en revisión vigente",
            "Transiciones vigentes", "Pruebas sin disposición de trazabilidad", "Casos vigentes sin disposición")],
            [44, 116, 618, 0])
        self.assertEqual([metrics[key] for key in (
            "Roku físico: casos con reproducción visible",
            "Roku físico: casos con criterio pendiente")], [4, 4])
        self.assertEqual([metrics[key] for key in (
            "Roku-only: candidatos completos entregados",
            "Roku-only: instalaciones confirmadas",
            "Roku-only 0001: casos con observación parcial",
            "Roku-only: casos físicos sin ejecutar")], [5, 3, 6, 14])
        self.assertFalse(any(
            cell.data_type == "e"
            for sheet in cached for cell in sheet._cells.values()
        ))


if __name__ == "__main__":
    unittest.main()
