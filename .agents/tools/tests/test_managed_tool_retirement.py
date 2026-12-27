"""Verifica retiro y compatibilidad de metadatos sin abrir binarios."""
import ast
from hashlib import sha256
import importlib.util
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]
TOOLS = ROOT / ".agents/tools"
RETIRED = {
    "check_context", "desktop_delta", "differential", "external", "managed",
    "method_context", "rebuild", "semantics",
}
METADATA_ONLY = {"sha"}


class ManagedToolRetirementTest(unittest.TestCase):

    def test_history_executables_are_absent(self):
        present = {name for name in RETIRED if (TOOLS / f"{name}.py").exists()}
        if (ROOT / "build/reconcile.py").exists():
            present.add("build/reconcile")
        self.assertFalse(present, ", ".join(sorted(present)))

    def test_active_tools_do_not_import_retired_modules(self):
        dependencies = []
        for path in sorted(TOOLS.glob("*.py")):
            if path.stem in RETIRED:
                continue
            tree = ast.parse(path.read_text(encoding="utf8"))
            for node in ast.walk(tree):
                if isinstance(node, ast.Import):
                    modules = [item.name.split(".")[0] for item in node.names]
                elif isinstance(node, ast.ImportFrom):
                    modules = [(node.module or "").split(".")[0]]
                else:
                    continue
                dependencies.extend(f"{path.name}:{module}"
                                    for module in modules if module in RETIRED)
        self.assertEqual(dependencies, [])

    def test_toolchain_metadata_api_remains_available(self):
        adapter = TOOLS / "decompile.py"
        tree = ast.parse(adapter.read_text(encoding="utf8"))
        names = {item.name for item in tree.body if isinstance(item, ast.FunctionDef)}
        self.assertEqual(names, METADATA_ONLY, "Adapter still exposes analysis entry points")
        spec = importlib.util.spec_from_file_location("xpr_toolchain_metadata", adapter)
        self.assertIsNotNone(spec)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        self.assertEqual(module.PRIVATE, ROOT.parent / ".xpr-private")
        self.assertEqual(module.VERSION, "9.1.0.7988")
        self.assertEqual(module.PACKAGE, "ilspycmd.9.1.0.7988.nupkg")
        self.assertEqual(module.HASH, "2b5058f5ccc164c33b7aabf1a5eb0cf3d3a6af6c145aaf58efd3ed891443af7c")
        with tempfile.TemporaryDirectory() as temp:
            fixture = Path(temp) / "sample.txt"
            data = b"synthetic toolchain metadata only"
            fixture.write_bytes(data)
            self.assertEqual(module.sha(fixture), sha256(data).hexdigest())
