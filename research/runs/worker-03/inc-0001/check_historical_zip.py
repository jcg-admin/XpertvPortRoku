"""Caracteriza sólo la fase ZIP histórica, sin cargar el lector PE."""
import ast
import hashlib
import json
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path


def main():
    source = Path(sys.argv[1]).resolve()
    manifest = Path(sys.argv[2]).resolve()
    profile = sys.argv[3]
    revision = subprocess.check_output(
        ['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True
    ).strip()
    assert revision == '9b99313eb59e4a379f64b201be2e922e60f0bf67'
    sys.path.insert(0, str(source / 'research'))
    import packages
    path = source / 'build/candidates.py'
    tree = ast.parse(path.read_bytes())
    names = {'require', 'run', 'sha', 'describe', 'stage'}
    functions = [n for n in tree.body if isinstance(n, ast.FunctionDef)
                 and n.name in names]
    assert {n.name for n in functions} == names
    namespace = dict(ROOT=source, CHANNEL=packages.CHANNEL,
                     PROFILE=json.loads((source / 'build/profile.json').read_text()),
                     subprocess=subprocess, hashlib=hashlib)
    exec(compile(ast.Module(body=functions, type_ignores=[]), str(path), 'exec'), namespace)
    expected = dict((name, digest) for digest, name in
                    (line.split() for line in (manifest / 'checksums.sha256').read_text().splitlines()))
    record = json.loads((manifest / 'build-manifest.json').read_text())
    assert record['revision'] == revision
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        app = root / packages.CHANNEL.name
        sources = namespace['stage'](app, revision)
        assert sources == record['sources']
        target = root / 'Channel.zip'
        packages.build(app, target)
        digest = hashlib.sha256(target.read_bytes()).hexdigest()
        rows = []
        for name in ('Channel.zip', *packages.REFERENCES):
            rows.append(dict(name=name, expected=expected[name], actual=digest,
                             equal=digest == expected[name], mode='ZIP-only; aliases use identical bytes'))
        for name in ('Bridge.exe', 'Installer.exe'):
            rows.append(dict(name=name, expected=expected[name], actual=None,
                             equal=None, mode='blocked; no compiler or references'))
        metadata = []
        for name in ('build-manifest.json', 'sbom.cdx.json', 'validation-report.json'):
            actual = hashlib.sha256((manifest / name).read_bytes()).hexdigest()
            metadata.append(dict(name=name, expected=expected[name], actual=actual,
                                 equal=actual == expected[name]))
        entries = packages.inventory(target)
        historical = json.loads((manifest / 'validation-report.json').read_text())['zipEntries']
        same_entries = {k: list(v) for k, v in entries.items()} == historical
        print(json.dumps(dict(revision=revision, profile=profile, python=sys.version,
                              zlib=zlib.ZLIB_RUNTIME_VERSION, sources=len(sources),
                              zip_entries=len(entries), same_entries=same_entries,
                              artifacts=rows, stored_metadata=metadata), indent=2))
        assert same_entries and all(r['equal'] for r in metadata)


if __name__ == '__main__':
    main()
