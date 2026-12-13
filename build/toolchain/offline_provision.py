"""Entrada offline por consumidor; sin recuperación de red implícita."""
import argparse
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import platform
import re
import tarfile
import tempfile
import zipfile

from acquire_x02 import open_original, safe_path, selected, sha, verify

ROOT = Path(__file__).resolve().parents[2]
PLAN = ROOT / 'build/toolchain/x02-lots.json'
PROFILE_CONTRACT_SHA256 = 'dc9135419e8cf3b99cfd54ddf2ccd8efcee0545775e5cd8e014c8a3648f1f814'
OP_NODE = 'XPR-OP-NODE22-NPM10-0001'


def admit_profile(lot, approval, profile):
    """La autorización candidata no sustituye la aprobación anfitriona."""
    if profile == 'historical':
        record = approval.get('hosts', {}).get(lot, {})
        if record.get('profile_id', 'historical') != 'historical':
            raise ValueError('Perfil histórico no adjudicado')
        versions = ('v24.22.3', '11.19.1')
    elif profile == OP_NODE and lot in ('brs', 'bsc'):
        record = approval.get('hosts', {}).get(lot, {})
        if (record.get('profile_id') != profile or
                record.get('profile_contract_sha256') != PROFILE_CONTRACT_SHA256):
            raise ValueError('Perfil operativo no adjudicado')
        versions = ('v22.16.0', '10.9.2')
    else:
        raise ValueError('Perfil no autorizado para este lote')
    if lot in ('brs', 'bsc'):
        require_version(['node', '--version'], versions[0])
        require_version(['npm', '--version'], versions[1])
    return profile


def node_options(cache):
    return ['--offline', '--engine-strict', '--force=false', '--ignore-scripts', '--no-audit',
            '--no-fund', '--cache', str(cache)]


def auxiliary_wheel(plan, lot):
    """Un auxiliar de verificación no exige el lote docs completo."""
    if not lot.startswith('python_'):
        return None
    rows = [r for r in plan['entries'] if r.get('package') == 'packaging']
    if len(rows) != 1:
        raise ValueError('Identidad del verificador packaging no disponible')
    return rows[0]



def check_lot(plan, lot, payload, approval, plan_hash, *, auxiliary=False):
    """La integridad de bytes y la disposición de licencia son independientes."""
    if approval.get('plan_sha256') != plan_hash:
        raise ValueError('La aprobación no corresponde al inventario')
    decisions = approval.get('entries', {})
    rows = selected(plan, [lot])
    if auxiliary:
        aux = auxiliary_wheel(plan, lot)
        if aux and aux not in rows:
            rows.append(aux)
    for row in rows:
        item = verify(row, payload)
        if item is None:
            raise ValueError('Falta ' + row['file'])
        d = decisions.get(row['file'], {})
        if (d.get('sha256') != item['sha256'] or
                d.get('disposition') != 'approved_for_internal_use' or
                not d.get('license') or not d.get('notice_reference')):
            raise ValueError('Licencia/custodia pendiente: ' + row['file'])
    return rows



def load_approval(path, expected):
    """Verifica la identidad comunicada por Dirección antes de leer su JSON."""
    with open_original(path.absolute().parent, path.name) as stream:
        raw = stream.read()
    if hashlib.sha256(raw).hexdigest() != expected:
        raise ValueError('Identidad de adjudicación incorrecta')
    return json.loads(raw)


@contextmanager
def verified_stage(plan, lot, payload, approval, plan_hash):
    """Copia a un área privada y reverifica los bytes antes de consumirlos."""
    rows = check_lot(plan, lot, payload, approval, plan_hash, auxiliary=True)
    with tempfile.TemporaryDirectory(prefix='xpr-verified-') as directory:
        stage = Path(directory)
        for row in rows:
            dest = safe_path(stage, row['file'])
            dest.parent.mkdir(parents=True, exist_ok=True)
            with open_original(payload, row['file']) as original:
                with dest.open('xb') as copied:
                    shutil.copyfileobj(original, copied)
        check_lot(plan, lot, stage, approval, plan_hash, auxiliary=True)
        yield stage


def verify_net48(package):
    """Comprueba presencia de la referencia; no cualifica su compilación."""
    with zipfile.ZipFile(package) as archive:
        if 'build/.NETFramework/v4.8/mscorlib.dll' not in archive.namelist():
            raise ValueError('Faltan referencias net48')


def run(args, cwd=None, env=None, capture=False):
    return subprocess.run(args, cwd=cwd, env=env, check=True, text=True,
                          stdout=subprocess.PIPE if capture else None).stdout


def clean_node_environment(env):
    """Separa la configuración Node de las variables heredadas."""
    return {k: v for k, v in env.items()
            if not k.lower().startswith('npm_config_') and
            k not in ('NODE_OPTIONS', 'NODE_PATH')}


def require_version(args, expected):
    # npm --version ejecuta JavaScript incluso antes de restaurar.
    kwargs = {'capture': True}
    if Path(args[0]).name in ('node', 'npm', 'npm-cli.js'):
        kwargs['env'] = clean_node_environment(os.environ)
    actual = run(args, **kwargs).strip()
    if actual != expected:
        raise ValueError(f'Versión incompatible: {actual}; requerida {expected}')


# Los binarios del propio lote no son requisitos de instalación previos.
HOST_TOOLS = {
    'brs': ('node', 'npm'),
    'bsc': ('node', 'npm'),
    'python_analysis': ('python3.12', 'uv'),
    'python_diagnostics': ('python3.12', 'uv'),
    'python_docs': ('python3.12', 'uv'),
    'dotnet_and_net48': (),
    'ilspy': ('dotnet',),
    'plantuml': ('java', 'dot'),
}


def observe_host(lot):
    """Registra las identidades del anfitrión sin ejecutar consumidores."""
    if lot not in HOST_TOOLS:
        raise ValueError('Lote no autorizado')
    system = platform.freedesktop_os_release()
    tools = {}
    for name in HOST_TOOLS[lot]:
        found = shutil.which(name)
        if found is None:
            tools[name] = None
            continue
        path = Path(found).resolve(strict=True)
        tools[name] = {'path': str(path), 'sha256': sha(path)}
    return {'platform': f'{platform.system().lower()}-{platform.machine()}',
            'os_id': system.get('ID'), 'os_version': system.get('VERSION_ID'),
            'libc': list(platform.libc_ver()), 'tools': tools}


def check_host_approval(lot, approval):
    """Exige adjudicación anfitriona vinculada al manifiesto de Dirección."""
    record = approval.get('hosts', {}).get(lot, {})
    if record.get('disposition') != 'approved_for_installation':
        raise ValueError('Falta adjudicación anfitriona de Dirección')
    for key in ('abi_evidence_sha256', 'provenance_evidence_sha256'):
        digest = record.get(key, '')
        if not isinstance(digest, str) or not re.fullmatch('[0-9a-f]{64}', digest):
            raise ValueError('Identidad de evidencia anfitriona ausente: ' + key)
    actual = observe_host(lot)
    if (actual['platform'] != 'linux-x86_64' or actual['os_id'] != 'debian'
            or actual['os_version'] != '13'
            or actual['libc'] != ['glibc', '2.41']):
        raise ValueError('Plataforma o familia ABI no adjudicada')
    if any(value is None for value in actual['tools'].values()):
        raise ValueError('Falta ejecutable anfitrión requerido')
    if record.get('snapshot') != actual:
        raise ValueError('Identidad anfitriona distinta de la autorizada')
    return actual


def verify_locked_group(lot, dest, venv, env):
    """Exige el lock original para un grupo sin depender de los otros."""
    group = {'python_analysis': 'analysis', 'python_diagnostics': 'diagnostics',
             'python_docs': 'docs'}[lot]
    names = ('pyproject.toml', 'uv.lock', '.python-version')
    project = dest / 'locked-project'
    project.mkdir()
    for name in names:
        shutil.copyfile(ROOT / name, project / name)
    before = [sha(ROOT / name) for name in names]
    locked_env = dict(env, UV_PROJECT_ENVIRONMENT=str(venv.resolve()),
                      UV_CACHE_DIR=str((dest / 'cache').resolve()))
    for key in ('VIRTUAL_ENV', 'PYTHONHOME', 'PYTHONPATH'):
        locked_env.pop(key, None)
    try:
        run(['uv', 'sync', '--locked', '--offline', '--no-build',
             '--no-python-downloads', '--only-group', group,
             '--project', str(project), '--python', 'python3.12'],
            cwd=project, env=locked_env)
        run(['uv', 'pip', 'check', '--offline', '--python',
             str(venv / 'bin/python')], env=locked_env)
    finally:
        if (before != [sha(ROOT / name) for name in names] or
                before != [sha(project / name) for name in names]):
            raise ValueError('Autoridad Python alterada')


def verify_wheel_tags(rows, auxiliary, payload, python):
    """Usa packaging verificado y el intérprete efectivo, no tags estimados."""
    script = r"""
import sys, zipfile
from email.parser import BytesParser
from pathlib import Path
sys.path.insert(0, sys.argv[1])
from packaging.tags import parse_tag, sys_tags
from packaging.utils import parse_wheel_filename
supported = set(sys_tags())
for raw in sys.argv[2:]:
    path = Path(raw)
    _, _, _, named = parse_wheel_filename(path.name)
    with zipfile.ZipFile(path) as archive:
        wheels = [n for n in archive.namelist() if n.endswith('.dist-info/WHEEL')]
        if len(wheels) != 1:
            raise ValueError('Metadatos WHEEL ambiguos: ' + path.name)
        message = BytesParser().parsebytes(archive.read(wheels[0]))
        internal = set().union(*(parse_tag(t) for t in message.get_all('Tag', [])))
    if named != internal or not named & supported:
        raise ValueError('Tags WHEEL incompatibles: ' + path.name)
"""
    run([str(python), '-I', '-c', script, str(payload / auxiliary['file']),
         *[str(payload / row['file']) for row in rows]])


NODE_SEEDER_SHA256 = 'fdc334e3453598c148b18d26cb33a80e61c948af973bcccdaa3a77490d144811'


def node_tree_identity(root):
    """Fija dependencias instaladas, locks y enlaces internos sin seguirlos."""
    root = root.absolute()
    safe_path(root.parent, root.name)
    module_root = safe_path(root, 'node_modules')
    if not module_root.is_dir():
        raise ValueError('Falta árbol instalado')
    entries = []
    for name in ('package.json', 'package-lock.json'):
        path = safe_path(root, name)
        if not path.is_file():
            raise ValueError('Falta autoridad del árbol instalado: ' + name)
        entries.append({'path': name, 'mode': path.stat().st_mode & 0o777,
                        'size': path.stat().st_size, 'sha256': sha(path)})
    for folder, dirs, files in os.walk(module_root, followlinks=False):
        for name in sorted(dirs + files):
            path = Path(folder) / name
            row = {'path': path.relative_to(root).as_posix(),
                   'mode': path.lstat().st_mode & 0o777}
            if path.is_symlink():
                target = os.readlink(path)
                if (Path(target).is_absolute() or
                        not path.resolve(strict=True).is_relative_to(module_root)):
                    raise ValueError('Enlace fuera del árbol instalado')
                row['link'] = target
            elif path.is_file():
                row.update(size=path.stat().st_size, sha256=sha(path))
            elif path.is_dir():
                row['directory'] = True
            else:
                raise ValueError('Objeto no regular en árbol instalado')
            entries.append(row)
    entries.sort(key=lambda entry: entry['path'])
    digest = hashlib.sha256(json.dumps(entries, sort_keys=True,
                            separators=(',', ':')).encode()).hexdigest()
    return {'sha256': digest, 'entries': entries}


def installed_lock_graph(dest):
    """Contrasta cada instancia del lock, incluida su versión instalada."""
    packages = json.loads((dest / 'package-lock.json').read_text())['packages']
    installed, excluded = [], []
    for rel, record in sorted(packages.items()):
        if not rel:
            continue
        path = safe_path(dest, rel + '/package.json')
        if not path.is_file():
            if record.get('optional') and record.get('os') == ['darwin']:
                excluded.append(rel)
                continue
            raise ValueError('Falta instancia del lock: ' + rel)
        observed = json.loads(path.read_text())['version']
        if observed != record['version']:
            raise ValueError('Versión instalada distinta: ' + rel)
        installed.append({'path': rel, 'version': observed})
    return {'installed_lock_paths': len(installed),
            'excluded_optional': excluded, 'installed': installed}


def node_environment(env, dest):
    """Elimina configuración heredada y separa ambas capas de npm."""
    result = clean_node_environment(env)
    user = dest / '.npm-user.conf'
    global_ = dest / '.npm-global.conf'
    for path in (user, global_):
        with path.open('xb'):
            pass
        path.chmod(0o600)
    result.update(npm_config_offline='true', npm_config_force='false',
                  npm_config_userconfig=str(user),
                  npm_config_globalconfig=str(global_))
    return result


def restore_node(lot, payload, rows, dest, env, profile):
    """Núcleo común: sólo invocar tras verificar custodia y staging aplicables."""
    if lot not in ('brs', 'bsc'):
        raise ValueError('Consumidor Node incorrecto')
    dest = safe_path(dest.absolute().parent, dest.name)
    if dest.exists() or dest.is_symlink():
        raise ValueError('El destino debe ser nuevo')
    if dest.is_relative_to(ROOT):
        raise ValueError('El destino privado no debe estar en Git')
    dest.mkdir(mode=0o700, parents=True)
    cache = dest / '.cache'
    for file in ('package.json', 'package-lock.json'):
        shutil.copyfile(ROOT / 'build/toolchain' / lot / file,
                        dest / file)
    env = node_environment(env, dest)
    opts = node_options(cache)
    if profile == OP_NODE:
        seeder = ROOT / 'research/runs/coord-0024/seed-verified-cache.cjs'
        if sha(seeder) != NODE_SEEDER_SHA256:
            raise ValueError('Sembrador de caché no adjudicado')
        receipt = []
        for row in rows:
            observed = verify(row, payload)
            if observed is None:
                raise ValueError('Falta ' + row['file'])
            receipt.append({'payload_path': row['file'], 'url': row['url'],
                            'sha512': row['hashes']['sha512'],
                            'observed_sha256': observed['sha256']})
        with tempfile.TemporaryDirectory(prefix='xpr-npm-receipt-') as tmp:
            receipt_path = Path(tmp) / 'receipt.json'
            receipt_path.write_text(json.dumps({'packages': receipt}),
                                    encoding='utf-8')
            run(['node', str(seeder), str(receipt_path), str(payload),
                 str(cache)], cwd=dest, env=env)
    else:
        for row in rows:
            run(['npm', 'cache', 'add', str(payload / row['file']), *opts],
                cwd=dest, env=env)
    run(['npm', 'ci', *opts], cwd=dest, env=env)
    installed = run(['npm', 'ls', '--all', '--json', '--offline',
                     '--cache', str(cache)], cwd=dest, env=env, capture=True)
    (dest / 'installed.json').write_text(installed, encoding='utf-8')
    for file in ('package.json', 'package-lock.json'):
        if sha(dest / file) != sha(ROOT / 'build/toolchain' / lot / file):
            raise ValueError('Lock alterado: ' + file)
    expected = {'brs': '0.45.0', 'bsc': '0.73.9'}[lot]
    version = run([str(dest / 'node_modules/.bin' / lot), '--version'],
                  cwd=dest, env=env, capture=True).strip()
    if re.search(r"(?<![0-9.])" + re.escape(expected) +
                 r"(?![0-9.])", version) is None:
        raise ValueError('Versión de consumidor incorrecta: ' + version)
    graph = installed_lock_graph(dest)
    tree = node_tree_identity(dest)
    result = {'lot': lot, 'profile': profile, 'version_output': version,
              'lock_sha256': sha(dest / 'package-lock.json'),
              'package_sha256': sha(dest / 'package.json'),
              'installed_graph': graph, 'installed_tree_sha256': tree['sha256'],
              'installed_tree_entries': len(tree['entries'])}
    (dest / 'installed-tree.json').write_text(json.dumps(tree, indent=2) + '\n',
                                             encoding='utf-8')
    (dest / 'node-installation.json').write_text(json.dumps(result, indent=2) + '\n',
                                                encoding='utf-8')
    print(version)
    return result


def provision(lot, payload, approval, dest, profile='historical'):
    host = check_host_approval(lot, approval)
    admit_profile(lot, approval, profile)
    if os.uname().sysname != 'Linux' or os.uname().machine != 'x86_64':
        raise ValueError('Plataforma no autorizada')
    if platform.libc_ver()[0] != 'glibc':
        raise ValueError('ABI glibc requerida')
    plan = json.loads(PLAN.read_bytes())
    rows = check_lot(plan, lot, payload, approval, sha(PLAN))
    # No reutilizar instalaciones ni permitir su modificación parcial.
    if dest.exists() or dest.is_symlink():
        raise ValueError('El destino debe ser nuevo')
    env = dict(os.environ, UV_OFFLINE='1', UV_PYTHON_DOWNLOADS='never',
               npm_config_offline='true', DOTNET_CLI_TELEMETRY_OPTOUT='1',
               DOTNET_NOLOGO='1')
    if lot in ('brs', 'bsc'):
        restore_node(lot, payload, rows, dest, env, profile)
    elif lot.startswith('python_'):
        require_version(['python3.12', '--version'], 'Python 3.12.14')
        require_version(['uv', '--version'], 'uv 0.13.9')
        auxiliary = auxiliary_wheel(plan, lot)
        check_lot(plan, lot, payload, approval, sha(PLAN), auxiliary=True)
        verify_wheel_tags(rows, auxiliary, payload, host['tools']['python3.12']['path'])
        dest.mkdir(parents=True)
        req = dest / 'requirements.txt'
        req.write_text(''.join(f"{r['package']}=={r['version']} "
                              f"--hash=sha256:{r['hashes']['sha256']}\n"
                              for r in rows), encoding='utf-8')
        venv = dest / 'venv'
        env.update(UV_CACHE_DIR=str((dest / 'cache').resolve()))
        for key in ('VIRTUAL_ENV', 'PYTHONHOME', 'PYTHONPATH'):
            env.pop(key, None)
        run(['uv', 'venv', '--offline', '--python', 'python3.12', str(venv)],
            env=env)
        run(['uv', 'pip', 'sync', '--offline', '--no-index', '--find-links',
             str(payload / 'wheels'), '--require-hashes', '--python',
             str(venv / 'bin/python'), str(req)], env=env)
        run(['uv', 'pip', 'check', '--python', str(venv / 'bin/python')], env=env)
        verify_locked_group(lot, dest, venv, env)
    elif lot == 'dotnet_and_net48':
        dest.mkdir(parents=True)
        sdk = dest / 'dotnet'
        sdk.mkdir()
        package = payload / 'binary/dotnet-sdk-8.0.428-linux-x64.tar.gz'
        with tarfile.open(package, 'r:gz') as archive:
            archive.extractall(sdk, filter='data')
        for line in (ROOT / 'build/toolchain/compiler.sha256').read_text().splitlines():
            digest, name = line.split()
            if sha(sdk / name) != digest:
                raise ValueError('Compilador incorrecto: ' + name)
        verify_net48(payload / 'binary/net48.nupkg')
        shutil.copyfile(payload / 'binary/net48.nupkg', dest / 'net48.nupkg')
        env.update(DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(dest / 'home'))
        version = run([str(sdk / 'dotnet'), '--version'], env=env,
                      capture=True).strip()
        if version != '8.0.428':
            raise ValueError('SDK incompatible: ' + version)
        run([str(sdk / 'dotnet'), '--info'], env=env)
        run([str(sdk / 'dotnet'), str(sdk / 'sdk/8.0.428/Roslyn/bincore/csc.dll'),
             '-version'], env=env)
        print('DOTNET_ROOT=' + str(sdk))
        print('XPR_NET48=' + str(dest / 'net48.nupkg'))
    elif lot == 'ilspy':
        require_version(['dotnet', '--version'], '8.0.428')
        if dest.is_relative_to(ROOT):
            raise ValueError('ILSpy requiere custodia fuera del repositorio')
        dest.mkdir(mode=0o700, parents=True)
        package = payload / 'binary/ilspycmd.9.1.0.7988.nupkg'
        # Conservar el original en custodia; sólo consultar la versión.
        copy = dest / package.name
        shutil.copyfile(package, copy)
        copy.chmod(0o600)
        extracted = dest / 'tool'
        extracted.mkdir(mode=0o700)
        with zipfile.ZipFile(copy) as archive:
            for name in archive.namelist():
                path = Path(name)
                if path.is_absolute() or '..' in path.parts or '\\' in name:
                    raise ValueError('Ruta ZIP no autorizada')
            archive.extractall(extracted)
        cli = extracted / 'tools/net8.0/any/ilspycmd.dll'
        version = run(['dotnet', str(cli), '--disable-updatecheck', '--version'],
                      env=env, capture=True)
        if '9.1.0.7988' not in version:
            raise ValueError('ILSpy incompatible')
        print(version)
    elif lot == 'plantuml':
        dest.mkdir(parents=True)
        jar = dest / 'plantuml-1.2025.4.jar'
        shutil.copyfile(payload / 'binary/plantuml-1.2025.4.jar', jar)
        run(['java', '-version'], env=env)
        run(['dot', '-V'], env=env)
        run(['java', '-jar', str(jar), '-testdot'], env=env)
    else:
        raise ValueError('Lote no autorizado')
    (dest / 'profile.json').write_text(json.dumps({'profile': profile, 'lot': lot,
        'host': host, 'state': 'installed_pending_consumer_qualification'},
        indent=2) + '\n', encoding='utf-8')
    print('Lote instalado; cualificación funcional y cierre global separados')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('lot')
    p.add_argument('payload', type=Path)
    p.add_argument('approval', type=Path)
    p.add_argument('dest', type=Path)
    p.add_argument('--check-only', action='store_true')
    p.add_argument('--approval-sha256', required=True)
    p.add_argument('--profile', choices=['historical', OP_NODE], default='historical')
    args = p.parse_args()
    approval = load_approval(args.approval, args.approval_sha256)
    if args.check_only:
        rows = check_lot(json.loads(PLAN.read_bytes()), args.lot,
                         args.payload.absolute(), approval, sha(PLAN))
        print(f'{len(rows)} distribuciones verificadas y autorizadas; sin instalar')
    else:
        plan = json.loads(PLAN.read_bytes())
        with verified_stage(plan, args.lot, args.payload.absolute(),
                            approval, sha(PLAN)) as stage:
            provision(args.lot, stage, approval, args.dest.absolute(), args.profile)


if __name__ == '__main__':
    main()
