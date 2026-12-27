"""Verifica checkout LF de hooks POSIX sin normalizar otras rutas."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[3]
HOOKS = ("pre-commit", "commit-msg", "pre-push", "pre-rebase", "pre-merge-commit")
ENV = {
    **os.environ,
    "GIT_CONFIG_NOSYSTEM": "1",
    "GIT_CONFIG_GLOBAL": os.devnull,
    "GIT_AUTHOR_NAME": "Fixture",
    "GIT_AUTHOR_EMAIL": "fixture@example.invalid",
    "GIT_COMMITTER_NAME": "Fixture",
    "GIT_COMMITTER_EMAIL": "fixture@example.invalid",
}
SCRIPT = b"#!/bin/sh\nprintf 'synthetic\\n'\n"
DOCUMENT = b"Fixture documentation\n"


def git(root, *args):
    """Ejecuta Git local sin leer las preferencias del operador."""
    return subprocess.check_output(["git", "-C", str(root), *args], env=ENV,
                                   stderr=subprocess.PIPE, timeout=20)


class GitHookAttributesTest(unittest.TestCase):
    """Distingue la política de hooks de otros archivos de texto."""

    def test_lf_hooks_survive_crlf_checkout(self):
        with tempfile.TemporaryDirectory(prefix="xpr checkout LF ") as work:
            path = Path(work)
            source = path / "source"
            checkout = path / "checkout"
            source.mkdir()
            git(source, "init", "-q")
            (source / ".githooks").mkdir()
            for name in HOOKS:
                (source / ".githooks" / name).write_bytes(SCRIPT)
            (source / "notes.txt").write_bytes(DOCUMENT)
            (source / ".githooks" / "nonhook-notes.txt").write_bytes(DOCUMENT)
            attributes = ROOT / ".gitattributes"
            if attributes.is_file():
                (source / ".gitattributes").write_bytes(attributes.read_bytes())
            git(source, "add", "-A")
            git(source, "commit", "-qm", "Create synthetic hook fixture")
            git(path, "-c", "core.autocrlf=true", "clone", "-q", str(source), str(checkout))
            for name in HOOKS:
                with self.subTest(hook=name):
                    self.assertEqual((checkout / ".githooks" / name).read_bytes(), SCRIPT)
            self.assertEqual((checkout / "notes.txt").read_bytes(),
                             DOCUMENT.replace(b"\n", b"\r\n"))
            self.assertEqual((checkout / ".githooks" / "nonhook-notes.txt").read_bytes(),
                             DOCUMENT.replace(b"\n", b"\r\n"))


if __name__ == "__main__":
    unittest.main()
