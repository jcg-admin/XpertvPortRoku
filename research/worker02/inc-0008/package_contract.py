"""Fixtures y oráculo independiente de admisión ZIP; no ejecuta C#."""
import hashlib
import io
import json
from pathlib import Path
import re
import stat
import zipfile

# Límites exclusivos del fixture; los de producción requieren adjudicación.
LIMITS = dict(bytes=250000, expanded=300000, entries=16, entry=180000)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def build(version=50, extra=(), payload=b'PAYLOADMARKER'+b'x'*110000):
    stream = io.BytesIO()
    with zipfile.ZipFile(stream, 'w', zipfile.ZIP_STORED) as archive:
        for name, data in [('manifest', f'build_version={version}\n'),
                           ('fixture.bin', payload), *extra]:
            entry = zipfile.ZipInfo(name, date_time=(2020, 1, 1, 0, 0, 0))
            archive.writestr(entry, data)
    return stream.getvalue()


def fixtures():
    valid = build()
    corrupt = bytearray(valid)
    corrupt[valid.index(b'PAYLOADMARKER')] ^= 1
    return {
        'valid': (valid, True),
        'truncated': (valid[:-22], False),
        'bad-crc': (bytes(corrupt), False),
        'wrong-version': (build(version=49), False),
        'parent-path': (build(extra=[('../outside.bin', b'x')]), False),
        'drive-path': (build(extra=[('C:/outside.bin', b'x')]), False),
        'collision': (build(extra=[('FIXTURE.BIN', b'x')]), False),
        'file-parent': (build(extra=[('fixture.bin/child', b'x')]), False),
        'entry-count': (build(extra=[(f'd/{i}', b'x') for i in range(16)]), False),
        'oversize-entry': (build(payload=b'x'*180001), False),
    }


def accept(data, version=50, limits=LIMITS):
    """Oráculo de fixture. No autentica un paquete ni sustituye al Installer."""
    if len(data) > limits['bytes']:
        return False
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            entries = archive.infolist()
            if len(entries) > limits['entries']:
                return False
            names = set()
            files = set()
            total = 0
            for entry in entries:
                name = entry.filename.rstrip('/')
                parts = name.split('/')
                if (not name or '\\' in name or ':' in name or
                        any(p in ('', '.', '..') or p.endswith((' ', '.'))
                            for p in parts) or stat.S_ISLNK(entry.external_attr >> 16)):
                    return False
                key = name.casefold()
                if key in names:
                    return False
                names.add(key)
                if not entry.is_dir():
                    files.add(key)
                if entry.file_size > limits['entry']:
                    return False
                total += entry.file_size
                if total > limits['expanded']:
                    return False
            for name in names:
                parts = name.split('/')
                if any('/'.join(parts[:i]) in files for i in range(1, len(parts))):
                    return False
            if sum(e.filename == 'manifest' for e in entries) != 1:
                return False
            # zipfile comprueba CRC al leer completamente cada entrada.
            for entry in entries:
                count = 0
                with archive.open(entry) as stream:
                    while True:
                        block = stream.read(8192)
                        if not block:
                            break
                        count += len(block)
                        if count > entry.file_size or count > limits['entry']:
                            return False
                if count != entry.file_size:
                    return False
            manifest = archive.read('manifest').decode('utf-8', 'strict')
            versions = re.findall(r'^build_version=([0-9]+)\r?$', manifest, re.M)
            return len(versions) == 1 and int(versions[0]) == version
    except (OSError, ValueError, RuntimeError, zipfile.BadZipFile,
            NotImplementedError):
        return False


def materialize(root):
    root.mkdir(parents=True, exist_ok=True)
    results = []
    for name, (data, expected) in fixtures().items():
        (root / (name + '.zip')).write_bytes(data)
        actual = accept(data)
        historical_predicate = len(data) > 100000 and data[:2] == b'PK'
        assert actual == expected, name
        results.append(dict(id=name, sha256=sha(data), size=len(data),
                            expected=expected, independent_oracle=actual,
                            literal_predicate=historical_predicate))
    return results


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument('directory', type=Path)
    args = parser.parse_args()
    print(json.dumps({'limits_fixture_only': LIMITS,
                      'cases': materialize(args.directory)}, indent=2))
