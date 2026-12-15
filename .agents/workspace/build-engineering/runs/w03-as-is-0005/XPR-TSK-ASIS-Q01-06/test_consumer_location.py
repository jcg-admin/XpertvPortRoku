"""Ejercita únicamente archivos y módulos sintéticos pequeños."""
import hashlib
from pathlib import Path
import tempfile
import unittest

from location_contract import (
    explicit_repository_root,
    relocation_index,
    resolve_relocated_bytes,
    select_import_bytes,
    verified_bytes,
)


class ConsumerLocationTests(unittest.TestCase):
    """Pruebas de precondiciones de resolución, sin procesos externos."""

    def setUp(self):
        """Crea una raíz y un fixture con identidad independiente."""
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        (self.root / 'build').mkdir()
        (self.root / 'uv.lock').write_bytes(b'fixture')
        self.payload = b'fixture exacto\n'
        self.expected = hashlib.sha256(self.payload).hexdigest()
        self.source = 'archive/original.json'
        self.destination = 'workspace/deep/evidence/original.json'
        self.target = self.root / self.destination
        self.target.parent.mkdir(parents=True)
        self.target.write_bytes(self.payload)
        self.record = {
            'source': self.source,
            'destination': self.destination,
            'sha256': self.expected,
        }

    def test_explicit_root_independent_of_depth(self):
        """Una raíz explícita no cambia con la profundidad del archivo."""
        self.assertEqual(explicit_repository_root(self.root), self.root)
        for depth in (2, 5, 7):
            path = self.root.joinpath(*(['nested'] * depth), 'script.py')
            self.assertNotEqual(path.parent, self.root)
            self.assertEqual(explicit_repository_root(self.root), self.root)

    def test_missing_root(self):
        """La ausencia de raíz no activa búsqueda implícita."""
        with self.assertRaisesRegex(ValueError, 'root_required'):
            explicit_repository_root(None)

    def test_wrong_root(self):
        """Una carpeta existente sin marcadores no es la raíz."""
        with self.assertRaisesRegex(ValueError, 'markers_missing'):
            explicit_repository_root(self.target.parent)

    def test_missing_destination_no_fallback(self):
        """Un destino ausente no se sustituye por otro archivo."""
        self.target.unlink()
        with self.assertRaisesRegex(ValueError, 'destination_missing'):
            resolve_relocated_bytes(self.root, [self.record], self.source)

    def test_same_size_wrong_identity(self):
        """La igualdad de tamaño no concede igualdad de identidad."""
        self.target.write_bytes(b'x' * len(self.payload))
        with self.assertRaisesRegex(ValueError, 'identity_mismatch'):
            resolve_relocated_bytes(self.root, [self.record], self.source)

    def test_exact_identity(self):
        """La ruta reubicada devuelve los mismos bytes."""
        self.assertEqual(resolve_relocated_bytes(
            self.root, [self.record], self.source), self.payload)

    def test_destination_collision(self):
        """Dos orígenes no pueden compartir destino."""
        other = dict(self.record, source='other/file')
        with self.assertRaisesRegex(ValueError, 'location_collision'):
            relocation_index([self.record, other])

    def test_duplicate_source(self):
        """Un origen no puede apuntar a dos destinos."""
        other = dict(self.record, destination='other/file')
        with self.assertRaisesRegex(ValueError, 'location_collision'):
            relocation_index([self.record, other])

    def test_stale_source_present(self):
        """Una copia vieja presente no se elige silenciosamente."""
        stale = self.root / self.source
        stale.parent.mkdir()
        stale.write_bytes(self.payload)
        with self.assertRaisesRegex(ValueError, 'candidate_collision'):
            resolve_relocated_bytes(self.root, [self.record], self.source)

    def test_ambiguous_import(self):
        """Dos candidatos de importación no equivalen a identidad fijada."""
        duplicate = self.root / 'shadow.py'
        duplicate.write_bytes(self.payload)
        with self.assertRaisesRegex(ValueError, 'ambiguous_or_wrong'):
            select_import_bytes(self.root, self.destination, self.expected,
                                [self.target, duplicate])

    def test_explicit_import(self):
        """La ubicación única y el digest permiten leer el stub exacto."""
        self.assertEqual(select_import_bytes(
            self.root, self.destination, self.expected, [self.target]),
            self.payload)

    def test_path_escape(self):
        """Una ruta relativa no puede escapar de la raíz."""
        with self.assertRaisesRegex(ValueError, 'location_invalid'):
            verified_bytes(self.root, '../outside', self.expected)

    def test_symlink(self):
        """Un enlace a otro contenido dentro de la raíz se rechaza."""
        link = self.root / 'link.json'
        link.symlink_to(self.target)
        with self.assertRaisesRegex(ValueError, 'location_symlink'):
            verified_bytes(self.root, 'link.json', self.expected)

    def test_unmapped_source(self):
        """Una referencia histórica sin mapa no se resuelve por nombre."""
        with self.assertRaisesRegex(ValueError, 'location_unmapped'):
            resolve_relocated_bytes(self.root, [self.record], 'other.json')


    def test_dangling_historical_symlink(self):
        """Una ruta obsoleta con enlace roto sigue siendo una colisión."""
        stale = self.root / self.source
        stale.parent.mkdir()
        stale.symlink_to(self.root / 'missing')
        with self.assertRaisesRegex(ValueError, 'candidate_collision'):
            resolve_relocated_bytes(self.root, [self.record], self.source)

    def test_invalid_historical_source(self):
        """No se admite una ruta histórica fuera de la raíz."""
        record = dict(self.record, source='../outside')
        with self.assertRaisesRegex(ValueError, 'location_invalid'):
            resolve_relocated_bytes(self.root, [record], '../outside')

    def test_invalid_destination_map(self):
        """El manifiesto rechaza destinos no canónicos antes de leer."""
        record = dict(self.record, destination='workspace/../outside')
        with self.assertRaisesRegex(ValueError, 'location_invalid'):
            relocation_index([record])

if __name__ == '__main__':
    unittest.main(verbosity=2)
