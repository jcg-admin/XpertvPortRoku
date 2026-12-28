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


class ProjectManagementExportTest(unittest.TestCase):
    def test_sprint_summary_serialization_is_stable_across_hash_seeds(self):
        outputs = [
            subprocess.check_output(
                [sys.executable, "-B", "-c", PROJECT_SPRINT],
                cwd=ROOT, env=dict(os.environ, PYTHONHASHSEED=seed), timeout=30,
            )
            for seed in ("1", "2", "3")
        ]
        self.assertEqual(outputs[0], outputs[1])
        self.assertEqual(outputs[1], outputs[2])
        self.assertEqual(json.loads(outputs[0])["total"], 10)


if __name__ == "__main__":
    unittest.main()
