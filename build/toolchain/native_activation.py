"""Activa únicamente destinos cualificados por una adjudicación independiente."""
import argparse
import os
from pathlib import Path
import shlex
import shutil
import re
import subprocess

from offline_provision import (load_approval, sha, OP_NODE,
                               PROFILE_CONTRACT_SHA256, node_tree_identity)


def exports(approval):
    values = {}
    paths = []
    bound = {}
    node_pair = None
    records = approval.get('activation', {})
    if not records:
        raise ValueError('Falta adjudicación de activación')
    # Las exportaciones no pueden autorizar módulos externos al árbol.
    if set(records) & {'brs', 'bsc'} and any(
            os.environ.get(key) for key in ('NODE_OPTIONS', 'NODE_PATH')):
        raise ValueError('Entorno Node heredado no autorizado')
    for lot, record in sorted(records.items()):
        if record.get('disposition') != 'qualified_for_activation':
            raise ValueError('Consumidor no cualificado')
        if not re.fullmatch('[0-9a-f]{64}', record.get('qualification_evidence_sha256', '')):
            raise ValueError('Falta identidad de evidencia funcional')
        if record.get('profile_contract_sha256') != PROFILE_CONTRACT_SHA256:
            raise ValueError('Contrato de perfil incorrecto')
        profile = record.get('profile')
        if profile not in ('historical', OP_NODE) or (profile == OP_NODE and lot not in ('brs', 'bsc')):
            raise ValueError('Perfil fuera del alcance')
        path = Path(record['executable'])
        if not path.is_absolute() or sha(path.resolve(strict=True)) != record['executable_sha256']:
            raise ValueError('Identidad de ejecutable incorrecta')
        if not Path(record['root']).is_absolute():
            raise ValueError('Raíz no absoluta')
        root = Path(record['root']).resolve(strict=True)
        if lot == 'dotnet_and_net48':
            if path.resolve() != (root / 'dotnet').resolve(strict=True):
                raise ValueError('Ejecutable SDK ajeno a raíz')
            refs = Path(record['net48'])
            if not refs.is_absolute() or sha(refs) != record['net48_sha256']:
                raise ValueError('Referencias net48 incorrectas')
            version = subprocess.check_output([str(path), '--version'], text=True, cwd=root).strip()
            if version != '8.0.428' or version != record['version']:
                raise ValueError('SDK distinto del perfil histórico')
            values.update(DOTNET_ROOT=str(root), XPR_NET48=str(refs))
            bound["dotnet"] = path.resolve()
            paths.append(str(root))
        elif lot in ('brs', 'bsc'):
            if path != root / 'node_modules/.bin' / lot:
                raise ValueError('CLI no corresponde al destino')
            node = Path(record['node'])
            if not node.is_absolute() or sha(node.resolve(strict=True)) != record['node_sha256']:
                raise ValueError('Identidad Node incorrecta')
            if not (node.parent / 'node').is_file() or (node.parent / 'node').resolve() != node.resolve():
                raise ValueError('Node no corresponde a la resolución PATH')
            if not path.resolve().is_relative_to(root):
                raise ValueError('CLI fuera del destino autorizado')
            expected_tree = record.get('installed_tree_sha256', '')
            if not re.fullmatch('[0-9a-f]{64}', expected_tree):
                raise ValueError('Falta identidad del árbol instalado')
            if node_tree_identity(root)['sha256'] != expected_tree:
                raise ValueError('Identidad del árbol instalado incorrecta')
            bound['node'] = node.resolve()
            bound[lot] = path.resolve()
            node_version = 'v22.16.0' if profile == OP_NODE else 'v24.22.3'
            if subprocess.check_output([str(node), '--version'], text=True).strip() != node_version:
                raise ValueError('Node incompatible con perfil')
            if node_pair is not None and node_pair != (node.resolve(), profile):
                raise ValueError('Perfiles Node mezclados en una sesión')
            node_pair = (node.resolve(), profile)
            expected = {'brs': '0.45.0', 'bsc': '0.73.9'}[lot]
            cli_env = dict(os.environ, PATH=str(node.parent) + os.pathsep + os.environ.get('PATH', ''))
            version = subprocess.check_output([str(path), '--version'], text=True, env=cli_env, cwd=root).strip()
            if record.get('version') != expected or not re.search(r'(?<![0-9.])' + re.escape(expected) + r'(?![0-9.])', version):
                raise ValueError('CLI incompatible con perfil')
            # Los arneses históricos aún usan rutas hermanas; no crear enlaces automáticamente.
            values[lot.upper()] = str(path)
            paths.extend((str(node.parent), str(path.parent)))
        elif lot in ('python_analysis', 'python_diagnostics', 'python_docs'):
            if path != root / 'venv/bin/python':
                raise ValueError('Intérprete no corresponde al grupo')
            version = subprocess.check_output([str(path), '--version'], text=True).strip()
            if version != 'Python 3.12.14' or record.get('version') != version:
                raise ValueError('Python histórico incompatible')
            values['XPR_' + lot.upper()] = str(path)
            # No combinar venv independientes ni activar otro grupo implícitamente.
        else:
            raise ValueError('Activación aún no adjudicada para ' + lot)
    group = os.environ.get('XPR_PYTHON_GROUP')
    if group:
        selected = values.get('XPR_PYTHON_' + group.upper())
        if group not in ('analysis', 'diagnostics', 'docs') or not selected:
            raise ValueError('Grupo Python no adjudicado')
        interpreter = Path(selected)
        # Se permite un único ambiente legacy explícito, no una mezcla de grupos.
        values['UV_PROJECT_ENVIRONMENT'] = str(interpreter.parent.parent)
        paths.insert(0, str(interpreter.parent))
        bound['python3'] = interpreter.resolve()
    values['PATH'] = os.pathsep.join(dict.fromkeys(paths + [os.environ.get('PATH', '')]))
    for name, expected_path in bound.items():
        found = shutil.which(name, path=values['PATH'])
        if found is None or Path(found).resolve() != expected_path:
            raise ValueError('Resolución PATH no autorizada: ' + name)
    return '\n'.join('export ' + key + '=' + shlex.quote(value) for key, value in values.items())


def legacy_links(approval, repository):
    """Crea sólo aliases explícitos y no reemplaza destinos anteriores."""
    records = approval['activation']
    links = []
    for lot, name in (('brs', '.xpr'), ('bsc', '.roku-tools')):
        if lot not in records:
            continue
        record = records[lot]
        link = repository.resolve(strict=True).parent / name
        target = Path(record['root']).resolve(strict=True)
        if record.get('legacy_link') != str(link):
            raise ValueError('Alias legacy no adjudicado: ' + str(link))
        if link.is_symlink() or link.exists():
            if link.resolve() != target:
                raise ValueError('Alias legacy preexistente distinto: ' + str(link))
        else:
            links.append((link, target))
    for link, target in links:
        link.symlink_to(target, target_is_directory=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('approval', type=Path)
    parser.add_argument('sha256')
    parser.add_argument('--legacy-links', action='store_true')
    args = parser.parse_args()
    approval = load_approval(args.approval, args.sha256)
    output = exports(approval)
    if args.legacy_links:
        legacy_links(approval, Path(__file__).resolve().parents[2])
    print(output)


if __name__ == '__main__':
    main()
