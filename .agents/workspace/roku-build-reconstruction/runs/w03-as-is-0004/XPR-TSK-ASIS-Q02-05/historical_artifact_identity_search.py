"""Concilia inventario histórico congelado y fixtures pequeños sin búsqueda."""

import argparse
import hashlib
import io
import json
from pathlib import Path
import tarfile
import unittest
import zipfile


ARCHIVE_SUFFIXES = (
    '.zip', '.tar', '.tar.gz', '.tgz', '.tar.xz', '.tar.bz2', '.tbz2'
)


def digest(payload: bytes) -> str:
    """Calcula identidad exacta del contenido."""
    return hashlib.sha256(payload).hexdigest()


def identity_matches(records: list, candidates: list) -> list:
    """Agrupa por identidad, preservando perfiles y nombres históricos."""
    identities = []
    for expected in sorted({row['sha256'] for row in records}):
        matching_records = [
            row for row in records if row['sha256'] == expected
        ]
        size = matching_records[0]['size']
        if any(row['size'] != size for row in matching_records):
            raise ValueError('inconsistent_historical_size')
        hits = [
            row for row in candidates
            if row['size'] == size and row['sha256'] == expected
        ]
        identities.append({
            'sha256': expected,
            'size': size,
            'records': [
                {key: row[key] for key in ('profile', 'name')}
                for row in matching_records
            ],
            'disposition': (
                'exact_match' if hits else 'not_located_in_examined_scope'
            ),
            'matches': hits,
        })
    return identities


def reconcile_frozen_inventory(frozen: dict, manifest_root: Path) -> dict:
    """Verifica sólo los registros y ocho documentos fijados por perfil."""
    records = frozen['historical_records']
    inspected = {}
    for record in records:
        profile = record['profile']
        folder = manifest_root / (record['revision'] + '-' + profile)
        names = {
            'build-manifest.json': 'manifest_sha256',
            'checksums.sha256': 'checksums_sha256',
            'sbom.cdx.json': 'sbom_sha256',
            'validation-report.json': 'validation_sha256',
        }
        for name, identity_key in names.items():
            document = folder / name
            if digest(document.read_bytes()) != record[identity_key]:
                raise ValueError(f'historical_identity_mismatch: {document}')
            inspected[str(document.relative_to(manifest_root))] = (
                record[identity_key]
            )
        manifest = json.loads((folder / 'build-manifest.json').read_text())
        artifact = manifest['artifacts'][record['name']]
        if (artifact['sha256'], artifact['bytes']) != (
            record['sha256'], record['size']
        ) or manifest['revision'] != record['revision'] or (
            manifest['tree'] != record['tree']
        ):
            raise ValueError('historical_record_mismatch')
    actual = identity_matches(records, frozen['size_candidates'])
    if actual != frozen['identities']:
        raise ValueError('frozen_identity_population_mismatch')
    return {
        'historical_records': len(records),
        'identities': actual,
        'historical_documents': inspected,
        'frozen_inventory_preserved': True,
        'new_historical_search': False,
    }


def archive_entries(payload: bytes):
    """Lee metadatos y bytes sólo cuando un miembro es solicitado."""
    stream = io.BytesIO(payload)
    if zipfile.is_zipfile(stream):
        with zipfile.ZipFile(stream) as archive:
            for member in archive.infolist():
                if not member.is_dir():
                    yield (
                        member.filename, member.file_size,
                        lambda member=member: archive.read(member),
                    )
    else:
        with tarfile.open(fileobj=stream, mode='r:*') as archive:
            for member in archive:
                if member.isfile():
                    yield (
                        member.name, member.size,
                        lambda member=member: (
                            archive.extractfile(member).read()
                        ),
                    )


def inspect_fixture(payload: bytes, expected: list, *, max_members=20,
                    max_bytes=4096, max_levels=2) -> dict:
    """Inspecciona únicamente fixtures pequeños en memoria; nunca extrae."""
    candidates, omissions = [], []
    seen = set()
    sizes = {row['size'] for row in expected}
    budget = {'members': 0, 'declared_bytes': 0, 'exhausted': False}
    if len(payload) > max_bytes or max_levels < 1:
        raise ValueError('fixture_outside_budget')

    def visit(raw, locator, level):
        """Visita sólo miembros dentro del presupuesto autorizado."""
        archive_identity = digest(raw)
        if archive_identity in seen or budget['exhausted']:
            return
        seen.add(archive_identity)
        for name, size, read_member in archive_entries(raw):
            member_locator = locator + '!' + name
            if (
                budget['members'] + 1 > max_members
                or budget['declared_bytes'] + size > max_bytes
            ):
                budget['exhausted'] = True
                omissions.append((member_locator, 'budget exhausted'))
                break
            budget['members'] += 1
            budget['declared_bytes'] += size
            nested = name.lower().endswith(ARCHIVE_SUFFIXES)
            if name.lower().endswith('.7z'):
                omissions.append((member_locator, 'unsupported nested format'))
            if nested and level >= max_levels:
                omissions.append((member_locator, 'depth limit'))
            if size in sizes or (nested and level < max_levels):
                content = read_member()
                if len(content) != size:
                    raise ValueError('member_size_mismatch')
                if size in sizes:
                    candidates.append({
                        'locator': member_locator, 'size': size,
                        'sha256': digest(content),
                        'match': any(
                            row['sha256'] == digest(content)
                            and row['size'] == size for row in expected
                        ),
                    })
                if nested and level < max_levels:
                    visit(content, member_locator, level + 1)
            if budget['exhausted']:
                break

    visit(payload, 'synthetic_fixture', 1)
    return {
        'candidates': candidates, 'omissions': omissions, 'budget': budget,
        'identities': identity_matches(expected, candidates),
    }


def zip_fixture(members: dict) -> bytes:
    """Crea un contenedor sintético pequeño y determinista en memoria."""
    stream = io.BytesIO()
    with zipfile.ZipFile(stream, 'w') as archive:
        for name, content in members.items():
            archive.writestr(zipfile.ZipInfo(name), content)
    return stream.getvalue()


class FrozenIdentityTests(unittest.TestCase):
    """Contratos acotados sin reejecutar la búsqueda histórica."""

    expected = [{
        'profile': 'synthetic', 'name': 'expected.bin',
        'size': 3, 'sha256': digest(b'abc'),
    }]

    def test_equal_size_different_digest(self):
        """El mismo tamaño no demuestra identidad."""
        result = inspect_fixture(
            zip_fixture({'other.bin': b'abd'}), self.expected
        )
        self.assertEqual(len(result['candidates']), 1)
        self.assertFalse(result['candidates'][0]['match'])
        self.assertEqual(result['identities'][0]['matches'], [])

    def test_nested_exact_identity(self):
        """Encuentra bytes sintéticos exactos dentro del segundo nivel."""
        nested = zip_fixture({'renamed.bin': b'abc'})
        result = inspect_fixture(
            zip_fixture({'nested.zip': nested}), self.expected
        )
        self.assertTrue(result['candidates'][0]['match'])
        self.assertEqual(result['identities'][0]['disposition'], 'exact_match')

    def test_depth_limit(self):
        """No inspecciona un tercer nivel de archivo."""
        inner = zip_fixture({'expected.bin': b'abc'})
        middle = zip_fixture({'inner.zip': inner})
        outer = zip_fixture({'middle.zip': middle})
        result = inspect_fixture(outer, self.expected)
        self.assertEqual(result['identities'][0]['matches'], [])
        self.assertEqual(result['omissions'][0][1], 'depth limit')

    def test_member_budget(self):
        """Conserva el límite de población antes de leer otro miembro."""
        archive = zip_fixture({'first.bin': b'abd', 'second.bin': b'abc'})
        result = inspect_fixture(archive, self.expected, max_members=1)
        self.assertTrue(result['budget']['exhausted'])
        self.assertEqual(result['identities'][0]['matches'], [])

    def test_alias_grouping(self):
        """Conserva registros múltiples para una misma identidad."""
        alias = dict(self.expected[0], name='alias.bin')
        rows = identity_matches(self.expected + [alias], [])
        self.assertEqual(len(rows), 1)
        self.assertEqual(len(rows[0]['records']), 2)


def main() -> None:
    """Concilia documentos fijados y ejecuta sólo fixtures sintéticos."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('frozen_inventory', type=Path)
    parser.add_argument('manifest_root', type=Path)
    args = parser.parse_args()
    result = reconcile_frozen_inventory(
        json.loads(args.frozen_inventory.read_text()), args.manifest_root
    )
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(
        FrozenIdentityTests
    )
    outcome = unittest.TextTestRunner(verbosity=2).run(suite)
    result['fixture_tests'] = outcome.testsRun
    result['fixture_failures'] = len(outcome.failures) + len(outcome.errors)
    print(json.dumps(result, indent=2))
    raise SystemExit(not outcome.wasSuccessful())


if __name__ == '__main__':
    main()
