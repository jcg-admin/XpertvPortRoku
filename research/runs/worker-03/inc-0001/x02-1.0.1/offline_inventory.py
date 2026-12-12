"""Inventario de insumos fijados y recepción offline sin instalaciones."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import tomllib
from urllib.parse import urlsplit


def digest(path, algorithm):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, algorithm).hexdigest()


def checksums(path):
    return {name: value for value, name in
            (line.split() for line in path.read_text().splitlines() if line)}


def inventory(root):
    locks = root / 'build/toolchain'
    historical = checksums(locks / 'support.sha256')
    npm = {}
    for tool in ('brs', 'bsc'):
        entries = json.loads((locks / tool / 'package-lock.json').read_text())
        for path, entry in entries['packages'].items():
            if not path:
                continue
            url = entry['resolved']
            if urlsplit(url).netloc != 'registry.npmjs.org':
                raise ValueError(url)
            algo, encoded = entry['integrity'].split('-', 1)
            if algo != 'sha512':
                raise ValueError(algo)
            sri = base64.b64decode(encoded, validate=True).hex()
            name = urlsplit(url).path.rsplit('/', 1)[-1]
            allowed = (entry.get('os', ['linux']).count('linux') > 0
                       and entry.get('cpu', ['x64']).count('x64') > 0)
            row = npm.setdefault(url, dict(
                kind='npm', url=url, file=f'npm/{sri[:24]}/{name}',
                hashes={'sha512': sri}, required=False, uses=[]))
            if row['hashes']['sha512'] != sri:
                raise ValueError('SRI inconsistente')
            row['required'] |= allowed
            row['uses'].append(dict(tool=tool, path=path,
                                    version=entry['version'],
                                    linux_x64=allowed))
            if name in historical:
                row['hashes']['sha256'] = historical[name]
    wheels = []
    for package in tomllib.loads((root / 'uv.lock').read_text())['package']:
        if 'registry' not in package['source']:
            continue
        candidates = []
        for wheel in package['wheels']:
            name = urlsplit(wheel['url']).path.rsplit('/', 1)[-1]
            if wheel['hash'].split(':')[0] != 'sha256':
                raise ValueError(name)
            candidates.append(dict(kind='wheel', package=package['name'],
                version=package['version'], file=f'wheels/{name}',
                url=wheel['url'], size=wheel['size'],
                hashes={'sha256': wheel['hash'].split(':')[1]},
                required=False))
        # Preferir la rueda histórica cuando está fijada; después universal
        # o manylinux compatible con CPython 3.12 x86-64 (no musllinux).
        pinned = dict((pin.split('==')[0], h.split(':')[1])
                      for pin, h in (line.split(' --hash=') for line in
                          (locks / 'analysis.lock').read_text().splitlines()))
        pinned.update({name.split('-')[0].replace('_', '-'): sha
                       for name, sha in historical.items()
                       if name.endswith('.whl')})
        compatible = [w for w in candidates if
                      w['file'].endswith('-none-any.whl') or
                      ('manylinux' in w['file'] and 'x86_64' in w['file'])]
        if not compatible:
            raise ValueError(package['name'])
        if package['name'] in pinned:
            compatible = [w for w in compatible if
                          w['hashes']['sha256'] == pinned[package['name']]]
            if len(compatible) != 1:
                raise ValueError(package['name'])
        compatible.sort(key=lambda w: ('-none-any.whl' not in w['file'],
                                       'cp312-cp312' not in w['file'],
                                       w['file']))
        compatible[0]['required'] = True
        wheels.extend(candidates)
    binary = []
    urls = {
        'dotnet-sdk-8.0.428-linux-x64.tar.gz':
            'https://builds.dotnet.microsoft.com/dotnet/Sdk/8.0.428/'
            'dotnet-sdk-8.0.428-linux-x64.tar.gz',
        'net48.nupkg': 'https://api.nuget.org/v3-flatcontainer/'
            'microsoft.netframework.referenceassemblies.net48/1.0.3/'
            'microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg',
        'plantuml-1.2025.4.jar': 'https://repo.maven.apache.org/maven2/'
            'net/sourceforge/plantuml/plantuml/1.2025.4/plantuml-1.2025.4.jar',
        'ilspycmd.9.1.0.7988.nupkg': 'https://api.nuget.org/v3-flatcontainer/'
            'ilspycmd/9.1.0.7988/ilspycmd.9.1.0.7988.nupkg',
    }
    fixed = checksums(locks / 'downloads.sha256')
    fixed['plantuml-1.2025.4.jar'] = historical['plantuml-1.2025.4.jar']
    source = (root / 'research/decompile.py').read_text()
    version = re.search(r'^VERSION = "([^"]+)"', source, re.M)[1]
    fixed[f'ilspycmd.{version}.nupkg'] = re.search(
        r'^HASH = "([0-9a-f]{64})"', source, re.M)[1]
    sdk_sha512 = re.search(r'[0-9a-f]{128}',
                           (root / 'build/provision.sh').read_text())[0]
    for name, sha in fixed.items():
        hashes = {'sha256': sha}
        if name.startswith('dotnet-sdk-'):
            hashes['sha512'] = sdk_sha512
        binary.append(dict(kind='binary', file=f'binary/{name}',
                           url=urls[name], hashes=hashes, required=True))
    rows = sorted([*npm.values(), *wheels, *binary], key=lambda x: x['file'])
    if len({r['file'] for r in rows}) != len(rows):
        raise ValueError('Rutas duplicadas')
    return rows


def verify(rows, directory):
    """Validar bytes originales; no constituye autorización de licencia."""
    results = []
    directory = directory.resolve()
    for row in rows:
        if not row['required']:
            continue
        path = directory / row['file']
        if not path.resolve().is_relative_to(directory) or any(
                p.is_symlink() for p in (path, *path.parents)
                if p != directory and p.is_relative_to(directory)):
            state = 'unsafe_path'
        elif not path.is_file():
            state = 'missing'
        elif ('size' in row and path.stat().st_size != row['size']) or any(
                digest(path, alg) != expected
                for alg, expected in row['hashes'].items()):
            state = 'mismatch'
        else:
            state = 'verified_bytes_only'
        results.append({'file': row['file'], 'state': state,
                        'sha256': digest(path, 'sha256')
                        if state == 'verified_bytes_only' else None})
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('--payload', type=Path)
    args = parser.parse_args()
    rows = inventory(args.root)
    output = rows if args.payload is None else verify(rows, args.payload)
    print(json.dumps(output, indent=2, ensure_ascii=False))
    if args.payload is not None and any(
            r['state'] != 'verified_bytes_only' for r in output):
        raise SystemExit(2)


if __name__ == '__main__':
    main()
