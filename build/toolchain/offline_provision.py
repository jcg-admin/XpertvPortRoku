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


def check_lot(plan, lot, payload, approval, plan_hash):
    """La integridad de bytes y la disposición de licencia son independientes."""
    if approval.get('plan_sha256') != plan_hash:
        raise ValueError('La aprobación no corresponde al inventario')
    decisions = approval.get('entries', {})
    rows = selected(plan, [lot])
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
    rows = check_lot(plan, lot, payload, approval, plan_hash)
    with tempfile.TemporaryDirectory(prefix='xpr-verified-') as directory:
        stage = Path(directory)
        for row in rows:
            dest = safe_path(stage, row['file'])
            dest.parent.mkdir(parents=True, exist_ok=True)
            with open_original(payload, row['file']) as original:
                with dest.open('xb') as copied:
                    shutil.copyfileobj(original, copied)
        check_lot(plan, lot, stage, approval, plan_hash)
        yield stage


def verify_net48(package):
    """Comprueba presencia de la referencia; no cualifica su compilación."""
    with zipfile.ZipFile(package) as archive:
        if 'build/.NETFramework/v4.8/mscorlib.dll' not in archive.namelist():
            raise ValueError('Faltan referencias net48')


def run(args, cwd=None, env=None, capture=False):
    return subprocess.run(args, cwd=cwd, env=env, check=True, text=True,
                          stdout=subprocess.PIPE if capture else None).stdout


def require_version(args, expected):
    actual = run(args, capture=True).strip()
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


def provision(lot, payload, approval, dest):
    check_host_approval(lot, approval)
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
        require_version(['node', '--version'], 'v24.22.3')
        require_version(['npm', '--version'], '11.19.1')
        dest.mkdir(parents=True)
        cache = dest / '.cache'
        for file in ('package.json', 'package-lock.json'):
            shutil.copyfile(ROOT / 'build/toolchain' / lot / file,
                            dest / file)
        opts = ['--offline', '--ignore-scripts', '--no-audit', '--no-fund',
                '--cache', str(cache)]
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
        print(version)
    elif lot.startswith('python_'):
        require_version(['python3.12', '--version'], 'Python 3.12.14')
        require_version(['uv', '--version'], 'uv 0.13.9')
        dest.mkdir(parents=True)
        req = dest / 'requirements.txt'
        req.write_text(''.join(f"{r['package']}=={r['version']} "
                              f"--hash=sha256:{r['hashes']['sha256']}\n"
                              for r in rows), encoding='utf-8')
        venv = dest / 'venv'
        run(['uv', 'venv', '--offline', '--python', 'python3.12', str(venv)],
            env=env)
        run(['uv', 'pip', 'sync', '--offline', '--no-index', '--find-links',
             str(payload / 'wheels'), '--require-hashes', '--python',
             str(venv / 'bin/python'), str(req)], env=env)
        run(['uv', 'pip', 'check', '--python', str(venv / 'bin/python')], env=env)
        # El control agregado uv sync --locked permanece separado.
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
    print('Lote instalado; cualificación funcional y cierre global separados')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('lot')
    p.add_argument('payload', type=Path)
    p.add_argument('approval', type=Path)
    p.add_argument('dest', type=Path)
    p.add_argument('--check-only', action='store_true')
    p.add_argument('--approval-sha256', required=True)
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
            provision(args.lot, stage, approval, args.dest.absolute())


if __name__ == '__main__':
    main()
