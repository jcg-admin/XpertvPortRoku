"""Audita metadatos adjudicados y prepara el control locked por grupo."""
import json
import os
from pathlib import Path
from urllib.parse import urlsplit

from packaging.requirements import Requirement
from packaging.tags import compatible_tags, cpython_tags
from packaging.utils import canonicalize_name, parse_wheel_filename
from packaging.version import Version

GROUPS = {'analysis': 'python_analysis', 'diagnostics': 'python_diagnostics',
          'docs': 'python_docs'}
# Target adjudicado, no tags efectivos de un intérprete aún no recibido.
TARGET_PLATFORMS = [f'manylinux_2_{minor}_x86_64' for minor in range(41, 4, -1)]
TARGET_PLATFORMS += ['manylinux2014_x86_64', 'manylinux2010_x86_64',
                     'manylinux1_x86_64', 'linux_x86_64']
TARGET_TAGS = set(cpython_tags((3, 12), ['cp312'], TARGET_PLATFORMS))
TARGET_TAGS.update(compatible_tags((3, 12), 'cp312', TARGET_PLATFORMS))
MARKERS = {'implementation_name': 'cpython', 'implementation_version': '3.12.14',
           'os_name': 'posix', 'platform_machine': 'x86_64',
           'platform_python_implementation': 'CPython', 'platform_system': 'Linux',
           'python_full_version': '3.12.14', 'python_version': '3.12',
           'sys_platform': 'linux', 'extra': ''}


def audit(plan, lock, project):
    """Rechaza divergencias del cierre, identidad y tags declarados."""
    packages = {p['name']: p for p in lock['package']}
    if len(packages) != len(lock['package']):
        raise ValueError('Ambiguous lock package names')
    root = packages['xpertvportroku']
    rows = {r['file']: r for r in plan['entries']}
    if len(rows) != plan['required_unique']:
        raise ValueError('Duplicate or missing inventory paths')
    result = {}
    for group, lot in GROUPS.items():
        direct = [Requirement(r) for r in project['dependency-groups'][group]]
        pending = [canonicalize_name(r.name) for r in direct
                   if not r.marker or r.marker.evaluate(MARKERS)]
        if set(pending) != {d['name'] for d in root['dev-dependencies'][group]}:
            raise ValueError('Direct dependencies disagree with lock')
        for req in direct:
            if req.name in pending and not req.specifier.contains(packages[canonicalize_name(req.name)]['version'], prereleases=True):
                raise ValueError('Project version disagrees with lock')
        closure = set()
        while pending:
            name = pending.pop()
            if name in closure:
                continue
            closure.add(name)
            for dep in packages[name].get('dependencies', []):
                if dep.get('marker'):
                    from packaging.markers import Marker
                    if not Marker(dep['marker']).evaluate(MARKERS):
                        continue
                pending.append(dep['name'])
        files = plan['lots'][lot]['files']
        if len(files) != len(set(files)):
            raise ValueError('Duplicate group file')
        actual = [rows[f] for f in files]
        if len(actual) != len(closure) or {r['package'] for r in actual} != closure:
            raise ValueError('Group closure mismatch: ' + group)
        details = []
        for row in actual:
            package = packages[row['package']]
            name, version, _, tags = parse_wheel_filename(Path(row['file']).name)
            if name != package['name'] or version != Version(package['version']) or row['version'] != package['version']:
                raise ValueError('Wheel version mismatch')
            if not tags & TARGET_TAGS:
                raise ValueError('Incompatible declared wheel tag: ' + row['file'])
            if Path(row['file']).name != Path(urlsplit(row['url']).path).name:
                raise ValueError('Wheel URL filename mismatch')
            if not any(w['url'] == row['url'] and w['hash'] == 'sha256:' + row['hashes']['sha256'] and w['size'] == row['size'] for w in package['wheels']):
                raise ValueError('Wheel identity mismatch: ' + row['file'])
            details.append({'file': row['file'], 'version': row['version'],
                            'matching_declared_tags': sorted(map(str, tags & TARGET_TAGS)),
                            'internal_WHEEL_tags': 'not_observed_original_absent'})
        result[group] = details
    return result


def locked_command(group, root, venv, interpreter):
    """No usa el intérprete del venv como origen de la sincronización."""
    if group not in GROUPS:
        raise ValueError('Unknown Python dependency group')
    return (['uv', 'sync', '--locked', '--offline', '--no-build',
             '--no-python-downloads', '--only-group', group, '--project',
             str(root), '--python', interpreter],
            {'UV_PROJECT_ENVIRONMENT': str(venv.resolve()),
             'UV_OFFLINE': '1', 'UV_PYTHON_DOWNLOADS': 'never'})
