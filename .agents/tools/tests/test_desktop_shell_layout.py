"""Ejecuta ambos shells con un SDK inerte y fuentes C# reales."""

from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]
SCRIPTS = ("compile_net48_characterization.sh", "run_portable_characterization.sh")
LEGACY = ("xupertv-roku/installer/XuperTvBridge.cs", "xupertv-roku/installer/XuperTvInstaller.cs")
CURRENT = ("xupertv-desktop/bridge/XuperTvBridge.cs", "xupertv-desktop/installer/XuperTvInstaller.cs")


class DesktopShellLayoutTests(unittest.TestCase):
    def setUp(self):
        lab = tempfile.TemporaryDirectory(prefix="desktop shell test ")
        self.addCleanup(lab.cleanup)
        self.root = Path(lab.name).resolve()
        self.sdk = self.root / "sdk"
        self.sdk.mkdir()
        (self.root / "fixtures").mkdir()
        stub = self.sdk / "dotnet"
        stub.write_text(
            '#!/usr/bin/env bash\nset -eu\n'
            'mkdir -p "$DOTNET_CLI_HOME"\n'
            'printf "%s\\n" "$@" >> "$DOTNET_CLI_HOME/../compiler.log"\n'
            'for arg; do\n'
            '  case "$arg" in\n'
            '    -out:*) echo stub > "${arg#-out:}" ;;\n'
            '    */XuperTvBridge.cs|*/XuperTvInstaller.cs) test -f "$arg" ;;\n'
            '  esac\n'
            'done\n',
        )
        stub.chmod(0o755)
        for name in (*SCRIPTS, "DesktopCharacterization.cs"):
            self.copy(f"tests/desktop/{name}")
        self.copy(".agents/tools/desktop_source_layout.py")

    def copy(self, source, destination=None):
        target = self.root / (destination or source)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / source, target)

    def run_script(self, script, label):
        out = self.root / f"{label}-{script}"
        result = subprocess.run(
            ["bash", str(self.root / "tests/desktop" / script), str(self.sdk),
             str(self.root / "fixtures"), str(out)],
            capture_output=True, text=True, timeout=15,
        )
        return result, out

    def test_both_layouts_use_exact_sources(self):
        outputs = {}
        for paths in (LEGACY, CURRENT):
            layout = paths[0].split("/")[0]
            for source, target in zip(CURRENT, paths):
                self.copy(source, target)
            for script in SCRIPTS:
                with self.subTest(layout=layout, script=script):
                    result, out = self.run_script(script, layout)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    if script.startswith("compile_net48"):
                        identities = (out / "compiler.log").read_text()
                    else:
                        identities = (out / "identities.sha256").read_text()
                        outputs[layout] = tuple(
                            (out / name).read_bytes()
                            for name in ("ProductDeclarations.cs", "BridgeDeclarations.cs")
                        )
                    for name in paths:
                        self.assertIn(name, identities)
            for name in paths:
                (self.root / name).unlink()
        if len(outputs) == 2:
            self.assertEqual(*outputs.values())

    def test_duplicate_source_stops_before_compiler(self):
        for source, target in zip(CURRENT, CURRENT):
            self.copy(source, target)
        self.copy(CURRENT[1], LEGACY[1])
        for script in SCRIPTS:
            with self.subTest(script=script):
                result, out = self.run_script(script, "duplicate")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Expected exactly one installer source", result.stderr)
                self.assertFalse((out / "compiler.log").exists())


if __name__ == "__main__":
    unittest.main()
