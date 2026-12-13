"""Reutiliza los diez contratos anteriores contra la interfaz nueva."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'inc-0011'))
import test_output_contract as prior
import output_contract_v2 as candidate

prior.check_output = candidate.check_output
prior.check_bridge = candidate.check_bridge
prior.check_pair = candidate.check_pair

if __name__ == '__main__':
    result = unittest.TextTestRunner(verbosity=2).run(
        unittest.defaultTestLoader.loadTestsFromTestCase(prior.OutputContract))
    raise SystemExit(0 if result.wasSuccessful() else 1)
