"""Descubrimiento diagnóstico por consumidor, sin instalar ni autorizar."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[2]
LOCKS = ROOT / 'build/toolchain'
LOTS = {
    'dotnet_and_net48': (), 'brs': ('node', 'npm', 'brs'),
    'bsc': ('node', 'npm', 'bsc'), 'python_analysis': ('python3.12', 'uv'),
    'python_diagnostics': ('python3.12', 'uv'),
    'python_docs': ('python3.12', 'uv'), 'ilspy': (),
    'plantuml': ('java', 'dot'),
}
EXPECTED = {'node': 'v24.22.3', 'npm': '11.19.1', 'brs': '0.45.0',
            'bsc': '0.73.9', 'python3.12': 'Python 3.12.14',
            'uv': 'uv 0.13.9'}


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def probe(executable, flag, env=None):
    try:
        proc = subprocess.run([str(executable), flag], cwd=ROOT, env=env,
                              capture_output=True, text=True, timeout=15)
        return {'exit': proc.returncode, 'stdout': proc.stdout.strip(),
                'stderr': proc.stderr.strip()}
    except (OSError, subprocess.TimeoutExpired) as error:
        return {'exit': None, 'error': str(error)}


def roots():
    home = Path.home()
    tools = os.environ.get('XPR_TOOLS', str(ROOT.parent/'.xpr-build'))
    explicit = os.environ.get('DOTNET_ROOT')
    found = shutil.which('dotnet')
    paths = ([Path(explicit)] if explicit else [])
    paths += [Path(found).resolve().parent] if found else []
    paths += [Path(tools)/'dotnet'] if tools else []
    paths += [home/'.dotnet', home/'.local/share/dotnet',
              Path('/usr/share/dotnet'), Path('/usr/lib/dotnet'),
              Path('/usr/local/share/dotnet'), Path('/opt/dotnet')]
    return list(dict.fromkeys(p.resolve() for p in paths))


def discover_dotnet():
    version = json.loads((ROOT/'global.json').read_text())['sdk']['version']
    locks = [line.split() for line in
             (LOCKS/'compiler.sha256').read_text().splitlines() if line.strip()]
    candidates = []
    for root in roots():
        exe = root/'dotnet'
        if not exe.is_file() or not os.access(exe, os.X_OK):
            continue
        env = dict(os.environ, DOTNET_ROOT=str(root), DOTNET_NOLOGO='1',
                   DOTNET_CLI_TELEMETRY_OPTOUT='1')
        checks = []
        for digest, name in locks:
            path = root/name
            actual = sha(path) if path.is_file() else None
            checks.append({'path': name, 'expected': digest, 'actual': actual,
                           'match': actual == digest})
        probes = {flag: probe(exe, flag, env) for flag in
                  ('--version', '--list-sdks', '--list-runtimes', '--info')}
        exact = (probes['--version'].get('exit') == 0 and
                 probes['--version'].get('stdout') == version and
                 all(p.get('exit') == 0 for p in probes.values()) and
                 any(line.split(' ', 1)[0] == version for line in
                     probes['--list-sdks'].get('stdout', '').splitlines()) and
                 bool(checks) and all(c['match'] for c in checks))
        candidates.append({'root': str(root), 'executable': str(exe),
                           'sha256': sha(exe), 'probes': probes,
                           'compiler': checks, 'matches_locked_sdk': exact,
                           'qualified': False})
    return {'required': version, 'searched_roots': [str(p) for p in roots()],
            'candidates': candidates,
            'selected': next((c for c in candidates
                              if c['matches_locked_sdk']), None)}


def discover_tool(name):
    found = shutil.which(name)
    tools = Path(os.environ.get('XPR_TOOLS', ROOT.parent/'.xpr-build'))
    paths = [Path(found)] if found else []
    paths += [tools/'bin'/name, tools/'venv/bin'/name,
              Path.home()/'.local/bin'/name]
    if name in ('node', 'npm'):
        paths += [tools/'node/bin'/name, Path('/usr/bin')/name,
                  Path('/usr/local/bin')/name]
        paths += [p/'bin'/name for p in sorted(
            (Path.home()/'.nvm/versions/node').glob('v*'))]
    if name in ('brs', 'bsc'):
        folder = '.xpr' if name == 'brs' else '.roku-tools'
        paths += [tools/'node'/folder/'node_modules/.bin'/name,
                  tools/name/'node_modules/.bin'/name]
    results = []
    for path in dict.fromkeys(paths):
        if not path.is_file() or not os.access(path, os.X_OK):
            continue
        result = probe(path, '-V' if name == 'dot' else '--version')
        results.append({'path': str(path), 'realpath': str(path.resolve()),
                        'sha256': sha(path.resolve()), 'probe': result,
                        'exact_version_text': result.get('stdout') ==
                        EXPECTED.get(name) if name in EXPECTED else None,
                        'qualified': False})
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('lot', choices=LOTS)
    args = parser.parse_args()
    report = {'lot': args.lot, 'platform': platform.platform(),
              'libc': list(platform.libc_ver()), 'qualified': False,
              'tools': {name: discover_tool(name) for name in LOTS[args.lot]}}
    if args.lot in ('dotnet_and_net48', 'ilspy'):
        report['dotnet'] = discover_dotnet()
    print(json.dumps(report, indent=2, ensure_ascii=False))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
