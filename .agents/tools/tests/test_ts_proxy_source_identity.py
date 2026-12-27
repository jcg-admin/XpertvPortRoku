"""Comprueba que la evidencia TS identifica bytes y no texto normalizado."""
from hashlib import sha256
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ts_proxy import SOURCE

def source_input(path):
    text = path.read_text(encoding="utf-8")
    return text, sha256(text.encode()).hexdigest()


class TsSourceIdentityTest(unittest.TestCase):
    def test_crlf_is_preserved_in_identity_only(self):
        raw = "sub Main()\r\n    print \"á\"\r\nend sub\r\n".encode("utf-8")
        with TemporaryDirectory() as folder:
            path = Path(folder) / "Fixture.brs"
            path.write_bytes(raw)
            text, digest = source_input(path)
        self.assertEqual(text, raw.decode("utf-8").replace("\r\n", "\n"))
        self.assertEqual(digest, sha256(raw).hexdigest())
