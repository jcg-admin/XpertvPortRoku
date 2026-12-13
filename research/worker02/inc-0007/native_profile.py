"""Descubrimiento privado y comprobación de huellas; no instala ni autoriza."""

import hashlib
import json
import os
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[3]


def digest(path):
    """Calcular SHA-256 sin cargar distribuciones grandes en memoria."""
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def pins(path):
    return dict((name, sha) for sha, name in
                (line.split() for line in path.read_text().splitlines()
                 if line.strip()))


def candidates(env, repository, system_roots=None):
    """Conservar DOTNET_ROOT previo y descubrir instalaciones fuera de PATH."""
    home = Path(env.get('HOME', str(Path.home())))
    tools = Path(env.get('XPR_TOOLS', repository.parent / '.xpr-build'))
    roots = [tools / 'dotnet', home / '.dotnet']
    if env.get('DOTNET_ROOT'):
        roots.insert(0, Path(env['DOTNET_ROOT']))
    found = shutil.which('dotnet', path=env.get('PATH', ''))
    paths = [Path(found)] if found else []
    roots += (system_roots if system_roots is not None else [
        Path('/usr/share/dotnet'), Path('/usr/lib/dotnet'),
        Path('/usr/lib64/dotnet'), Path('/usr/local/share/dotnet'),
        Path('/usr/local/lib/dotnet'), Path('/opt/dotnet')])
    paths += [root / 'dotnet' for root in roots]
    return list(dict.fromkeys(p.resolve() for p in paths))


def inspect(env, repository=ROOT, system_roots=None):
    """Verificar archivos fijados sin ejecutar un SDK aún no autorizado."""
    locks = repository / 'build/toolchain'
    profile = json.loads((repository / 'global.json').read_text())['sdk']
    compiler_pins = pins(locks / 'compiler.sha256')
    download_pins = pins(locks / 'downloads.sha256')
    home = Path(env.get('HOME', str(Path.home())))
    tools = Path(env.get('XPR_TOOLS', repository.parent / '.xpr-build'))
    result = {'profile': profile, 'lock_sha256': {
        str(p.relative_to(repository)): digest(p) for p in (
            repository / 'global.json', locks / 'compiler.sha256',
            locks / 'downloads.sha256')}, 'candidates': [], 'archives': []}
    for executable in candidates(env, repository, system_roots):
        files = []
        for name, expected in compiler_pins.items():
            path = executable.parent / name
            actual = digest(path) if path.is_file() else None
            files.append({'path': str(path), 'expected': expected,
                          'actual': actual, 'match': actual == expected})
        result['candidates'].append({
            'executable': str(executable),
            'exists': executable.is_file(),
            'executable_bit': os.access(executable, os.X_OK),
            'compiler_files': files,
            'compiler_hashes_match': all(f['match'] for f in files)})
    cache = Path(env.get('NUGET_PACKAGES', home / '.nuget/packages'))
    ref = ('microsoft.netframework.referenceassemblies.net48', '1.0.3')
    sources = {name: [tools / 'downloads' / name] for name in download_pins}
    sources['net48.nupkg'] += [cache.joinpath(*ref, '.'.join(ref) + '.nupkg')]
    if env.get('XPR_NET48'):
        sources['net48.nupkg'].append(Path(env['XPR_NET48']))
    for name, paths in sources.items():
        for path in dict.fromkeys(paths):
            actual = digest(path) if path.is_file() else None
            result['archives'].append({'name': name, 'path': str(path),
                'actual': actual, 'expected': download_pins[name],
                'match': actual == download_pins[name]})
    result['runtime_qualified'] = False
    result['authorization'] = 'not inferred; external approval required'
    return result


if __name__ == '__main__':
    print(json.dumps(inspect(os.environ), indent=2))
