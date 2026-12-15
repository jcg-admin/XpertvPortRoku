"""Contratos de recepción de archivos; se emplean exclusivamente fixtures."""
import hashlib
from hashlib import sha256
import os
import types
import json
from pathlib import Path, PurePosixPath
import tempfile
import unittest


def explicit_repository_root(value):
    """Exige una raíz explícita con marcadores del repositorio."""
    if not value:
        raise ValueError('repository_root_required')
    root = Path(value)
    if not root.is_absolute() or not root.is_dir():
        raise ValueError('repository_root_invalid')
    root = root.resolve()
    if not (root / 'uv.lock').is_file() or not (root / 'build').is_dir():
        raise ValueError('repository_root_markers_missing')
    return root


def relative_location(relative):
    """Rechaza localizadores no canónicos antes de cualquier lectura."""
    name = PurePosixPath(relative)
    if (name.is_absolute() or '..' in name.parts or not name.parts
            or str(name) != relative or '\\' in relative):
        raise ValueError('relative_location_invalid')
    return name


def verified_bytes(root, relative, expected):
    """Lee una ruta exacta, sin fallback, y verifica los bytes leídos."""
    name = relative_location(relative)
    root = Path(root).resolve()
    target = root.joinpath(*name.parts)
    if not target.resolve().is_relative_to(root):
        raise ValueError('location_outside_root')
    if any(root.joinpath(*name.parts[:index]).is_symlink()
           for index in range(1, len(name.parts) + 1)):
        raise ValueError('location_symlink')
    if not target.is_file():
        raise ValueError('destination_missing')
    payload = target.read_bytes()
    if sha256(payload).hexdigest() != expected:
        raise ValueError('identity_mismatch')
    return payload


def load_pinned_inventory_module(folder, expected):
    """Carga los bytes fijados, nunca un módulo homónimo de sys.path."""
    raw = verified_bytes(folder, 'offline_inventory.py', expected)
    module = types.ModuleType('pinned_offline_inventory')
    module.__file__ = str(Path(folder) / 'offline_inventory.py')
    exec(compile(raw, module.__file__, 'exec'), module.__dict__)
    return module


MODULE_SHA = (
    'b4270d86b45ea1c7e658929a538bef1c1ebc36a29a370eb95e5a9652df0fc220'
)
FIXTURE_SHA = (
    '166094ff310abd8f7852468d04152e073d62a26412e499d5c8d5d037711585e0'
)
_pinned_module = load_pinned_inventory_module(
    Path(__file__).resolve().parent, MODULE_SHA)
inventory, verify = _pinned_module.inventory, _pinned_module.verify


class ReceiptTests(unittest.TestCase):
    """Conserva los contratos de recepción del inventario histórico."""
    def setUp(self):
        """Prepara un directorio temporal y una entrada de recepción."""
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.payload = b'X02 synthetic fixture\n'
        self.rows = [{'file': 'npm/fixture.tgz', 'required': True,
                      'hashes': {'sha512': hashlib.sha512(self.payload).hexdigest(),
                                 'sha256': hashlib.sha256(self.payload).hexdigest()},
                      'size': len(self.payload)}]
        (self.root / 'npm').mkdir()

    def receipt(self):
        """Devuelve el estado de recepción de la entrada de prueba."""
        return verify(self.rows, self.root)[0]['state']

    def test_missing(self):
        """Comprueba la detección de un archivo ausente."""
        self.assertEqual(self.receipt(), 'missing')

    def test_matching(self):
        """Comprueba la aceptación de bytes con identidad correcta."""
        (self.root / 'npm/fixture.tgz').write_bytes(self.payload)
        self.assertEqual(self.receipt(), 'verified_bytes_only')

    def test_wrong_hash_same_size(self):
        """Rechaza contenido distinto con el mismo tamaño."""
        (self.root / 'npm/fixture.tgz').write_bytes(b'x' * len(self.payload))
        self.assertEqual(self.receipt(), 'mismatch')

    def test_wrong_size(self):
        """Rechaza contenido con tamaño distinto."""
        (self.root / 'npm/fixture.tgz').write_bytes(b'x')
        self.assertEqual(self.receipt(), 'mismatch')

    def test_symlink(self):
        """Rechaza un enlace en el archivo de recepción."""
        target = self.root / 'other'
        target.write_bytes(self.payload)
        (self.root / 'npm/fixture.tgz').symlink_to(target)
        self.assertEqual(self.receipt(), 'unsafe_path')

    def test_optional_not_required(self):
        """Omite una entrada que no es obligatoria."""
        self.rows[0]['required'] = False
        self.assertEqual(verify(self.rows, self.root), [])

    def test_parent_symlink(self):
        """Rechaza un enlace en un directorio padre."""
        (self.root / 'npm').rmdir()
        (self.root / 'other').mkdir()
        (self.root / 'other/fixture.tgz').write_bytes(self.payload)
        (self.root / 'npm').symlink_to(self.root / 'other')
        self.assertEqual(self.receipt(), 'unsafe_path')

    def test_inventory_lock_coverage(self):
        """Conserva los recuentos y el inventario fijado."""
        root = explicit_repository_root(
            os.environ.get('XPR_REPOSITORY_ROOT'))
        rows = inventory(root)
        self.assertEqual(len(rows), 294)
        self.assertEqual(sum(r['required'] for r in rows), 287)
        self.assertEqual(sum(len(r.get('uses', [])) for r in rows), 291)
        self.assertEqual(sum(r['kind'] == 'wheel' and r['required']
                             for r in rows), 35)
        self.assertEqual(rows, json.loads(verified_bytes(
            Path(__file__).resolve().parent,
            'acquisition-inventory.json', FIXTURE_SHA)))


if __name__ == '__main__':
    unittest.main(verbosity=2)
