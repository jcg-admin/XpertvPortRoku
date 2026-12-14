"""Contratos discriminantes de preservación y diagramas."""
import unittest
from check_structure import sha, validate_move, validate_plantuml, validate


class StructureContracts(unittest.TestCase):
    def test_identical_move(self):
        raw=b'historical document\n'
        record={'source':'old.rst','target':'new.rst','size':len(raw),'sha256':sha(raw)}
        validate_move(raw,record,raw,False)

    def test_altered_move(self):
        raw=b'historical document\n'
        record={'source':'old.rst','target':'new.rst','size':len(raw),'sha256':sha(raw)}
        with self.assertRaises(AssertionError):
            validate_move(raw,record,raw+b'x',False)

    def test_duplicate_move(self):
        raw=b'x'
        record={'source':'old.rst','target':'new.rst','size':1,'sha256':sha(raw)}
        with self.assertRaises(AssertionError):
            validate_move(raw,record,raw,True)

    def test_wrong_digest(self):
        raw=b'x'
        record={'source':'old.rst','target':'new.rst','size':1,'sha256':sha(b'y')}
        with self.assertRaises(AssertionError):
            validate_move(raw,record,raw,False)

    def test_diagram_envelope(self):
        validate_plantuml('@startuml\nA --> B\n@enduml\n')

    def test_truncated_diagram(self):
        with self.assertRaises(AssertionError):
            validate_plantuml('@startuml\nA --> B\n')

    def test_multiple_diagrams(self):
        with self.assertRaises(AssertionError):
            validate_plantuml('@startuml\n@enduml\n@startuml\n@enduml\n')

    def test_population(self):
        result=validate()
        self.assertEqual(result['moves'],3)
        self.assertEqual(result['areas'],10)


if __name__ == '__main__':
    unittest.main()
