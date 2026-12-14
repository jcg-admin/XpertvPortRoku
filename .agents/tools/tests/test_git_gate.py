"""Pruebas locales con identidades y mensajes sintéticos."""
import unittest
import sys
from pathlib import Path as _ToolPath
sys.path.insert(0, str(_ToolPath(__file__).resolve().parents[1]))
from unittest.mock import patch

if __package__:
    from . import git_gate as gate
else:
    import git_gate as gate

MESSAGE = "Verify the channel\n\nCatch regressions before shipping.\n"


class GitGateTest(unittest.TestCase):
    def errors(self, message):
        return list(gate.check(gate.AUTHOR, gate.COMMITTER, message))

    def test_limits(self):
        self.assertFalse(self.errors("A" * 50 + "\n\n" + "x" * 72))
        self.assertEqual(len(self.errors("A" * 51 + "\n\n" + "x" * 73)), 2)

    def test_invalid_subject(self):
        for subject in ("", "add tests", "Add tests.", "Fix: tests", "Build(ci)!: tests"):
            with self.subTest(subject=subject):
                self.assertTrue(self.errors(subject + "\n\nExplain why."))

    def test_body(self):
        for message in ("", "Add tests", "Add tests\n\n ", "Add tests\nExplain why.\nMore"):
            with self.subTest(message=message):
                self.assertTrue(self.errors(message))

    def test_identities(self):
        for author, committer in [("Other", gate.COMMITTER), (gate.AUTHOR, "Other")]:
            self.assertEqual(len(list(gate.check(author, committer, MESSAGE))), 1)

    def test_hook(self):
        with patch("sys.argv", ["gate", "--message", "file"]), \
                patch.object(gate.Path, "read_text", return_value=MESSAGE), \
                patch.object(gate, "git", side_effect=[
                    x + " 123 +0000\n" for x in (gate.AUTHOR, gate.COMMITTER)
                ]) as git:
            self.assertEqual(gate.main(), 0)
            self.assertEqual([c.args for c in git.call_args_list],
                             [("var", "GIT_AUTHOR_IDENT"), ("var", "GIT_COMMITTER_IDENT")])

    def test_range(self):
        record = "\0".join([gate.AUTHOR, gate.COMMITTER, MESSAGE])
        with patch("sys.argv", ["gate", "a..b"]), \
                patch.object(gate, "git", side_effect=[
                    "a", "b", "c\nb\n", record.replace(gate.AUTHOR, "Other"), record
                ]):
            self.assertEqual(gate.main(), 1)

    def test_empty_range(self):
        with patch.object(gate, "git", side_effect=["a", "a", ""]):
            with self.assertRaises(ValueError):
                gate.revisions("a..a")


if __name__ == "__main__":
    unittest.main()
