"""Comprueba que el resumen se serializa sin depender de la semilla de Python."""

import json
import os
from pathlib import Path
import subprocess
import sys
import unittest


ROOT = Path(__file__).resolve().parents[2]
PROJECT_SPRINT = """
import json
from pathlib import Path
import sys
sys.path.insert(0, ".agents/tools")
import project_management_own_sprint as sprint

root = Path.cwd()
plan = json.loads((root / sprint.SOURCE).read_bytes())
pbis = {pbi for item in plan["items"] for pbi in (item["pbi"], *item["related_pbi"])}
pbis.update(plan.get("product_scope", {}).get("historical_pbis", {}))
sheets = {
    "Product Backlog": {"headers": ["PBI"], "rows": [[pbi] for pbi in sorted(pbis)]},
    "Traceability Matrix": {"rows": []},
}
summary = {}
sprint.apply(root, sheets, summary)
print(json.dumps(summary["own_sprint"]))
"""


PROJECT_MODULAR_COMPLETION = """
import json
from pathlib import Path
import sys
sys.path.insert(0, ".agents/tools")
import project_management_modular_completion as completion

root = Path.cwd()
plan = json.loads((root / completion.SOURCE).read_bytes())
parents = sorted({item["parent"] for item in plan["items"]})
obligations = sorted({item["qualification_obligation"] for item in plan["items"]
                      if item["qualification_obligation"] is not None})
sheets = {
    "Modular Backlog": {
        "headers": ["Work key", "Planning kind", "PBI"],
        "rows": [[parent, "increment", "fixture-pbi"] for parent in parents],
    },
    "Action Register": {
        "headers": ["ID", "Record kind", "State"],
        "rows": [[item, "direct_obligation", "qualification"] for item in obligations],
    },
    "Traceability Matrix": {"rows": []},
}
summary = {}
completion.apply(root, sheets, summary)
print(json.dumps(summary["modular_completion"]))
"""


class ProjectManagementExportTest(unittest.TestCase):
    def assert_stable_projection(self, command):
        outputs = [
            subprocess.check_output(
                [sys.executable, "-B", "-c", command],
                cwd=ROOT, env=dict(os.environ, PYTHONHASHSEED=seed), timeout=30,
            )
            for seed in ("1", "2", "3")
        ]
        self.assertEqual(outputs[0], outputs[1])
        self.assertEqual(outputs[1], outputs[2])
        return json.loads(outputs[0])

    def test_sprint_summary_serialization_is_stable_across_hash_seeds(self):
        self.assertEqual(self.assert_stable_projection(PROJECT_SPRINT)["total"], 10)

    def test_modular_completion_serialization_is_stable_across_hash_seeds(self):
        counters = self.assert_stable_projection(PROJECT_MODULAR_COMPLETION)
        self.assertGreater(counters["completed_local"], 0)
        self.assertGreater(counters["awaiting_qualification"], 0)


if __name__ == "__main__":
    unittest.main()
