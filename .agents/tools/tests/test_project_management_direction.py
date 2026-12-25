"""Pruebas de autoridad y límites de la nueva ruta de ingeniería."""
from copy import deepcopy
from pathlib import Path
import unittest
from unittest.mock import patch

import project_management_direction as direction

ROOT = Path(__file__).resolve().parents[3]


class DirectionTests(unittest.TestCase):
    def test_preserves_historical_and_design_gates(self):
        policy = direction.read_direction(ROOT)
        self.assertEqual(policy["excluded_dependency"], [direction.C06, direction.C01])
        self.assertEqual(policy["operational"]["required"], [direction.C05])
        self.assertEqual(policy["historical"]["inventory_population"], 91)
        self.assertFalse(policy["historical"]["c01_accepted"])
        self.assertFalse(policy["operational"]["accepted"])

    def test_rejects_wrong_dependency_and_closure(self):
        base = direction.read_direction(ROOT)
        for mutate in (
            lambda value: value.update(excluded_dependency=[direction.C06, direction.C05]),
            lambda value: value["historical"].update(c01_accepted=True),
            lambda value: value["operational"].update(deployment_authorized=True),
            lambda value: value["authority"].update(message=""),
        ):
            wrong = deepcopy(base)
            mutate(wrong)
            with patch.object(direction.audit, "read", return_value=wrong), self.assertRaises(ValueError):
                direction.read_direction(ROOT)
