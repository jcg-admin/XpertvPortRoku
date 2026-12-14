"""Controles independientes; sólo lectura de la revisión integrada."""
import hashlib
import importlib.util
import json
import os
import platform
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import tomllib

from python_groups import audit

ROOT = Path(os.environ['XPR_INTEGRATED']).resolve()
OUT = Path(__file__).resolve().parent


def digest(path):
    with Path(path).open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def command(args):
    proc = subprocess.run(args, capture_output=True, text=True, timeout=25)
    return {'command': list(map(str, args)), 'exit': proc.returncode,
            'stdout': proc.stdout, 'stderr': proc.stderr}


def save(name, data):
    (OUT / name).write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n')


def module(path):
    spec = importlib.util.spec_from_file_location(path.stem, path)
    obj = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(obj)
    return obj


plan = json.loads((ROOT / 'build/toolchain/x02-lots.json').read_text())
lock = tomllib.loads((ROOT / 'uv.lock').read_text())
project = tomllib.loads((ROOT / 'pyproject.toml').read_text())
save('python-group-audit.json', {'authority': {n: digest(ROOT/n) for n in ('uv.lock','pyproject.toml','build/toolchain/x02-lots.json')}, 'target': 'CPython 3.12.14 Linux x86_64 glibc 2.41; declared filename tags only', 'groups': audit(plan,lock,project)})
# Nuevas evidencias de ELF y paquetes nativos, no sólo versiones.
observed = {}
for name, args in {'python3': ['--version'], 'python3.12': ['--version'], 'uv': ['--version'], 'node': ['--version'], 'npm': ['--version'], 'dotnet': ['--version'], 'brs': ['--version'], 'bsc': ['--version'], 'java': ['-version'], 'dot': ['-V'], 'ffmpeg': ['-version'], 'ffprobe': ['-version'], 'strace': ['--version']}.items():
    path = shutil.which(name)
    if not path:
        observed[name] = {'state': 'missing'}
        continue
    path = Path(path).resolve()
    item = {'state':'observed_not_authorized', 'resolved_path':str(path), 'sha256_installed_executable':digest(path), 'version':command([str(path), *args])}
    with path.open('rb') as stream:
        elf = stream.read(4) == b'\x7fELF'
    if elf:
        item['elf_header'] = command(['readelf','-h',str(path)])
        deps = command(['ldd',str(path)])
        item['linked_libraries'] = deps
        libs = set(re.findall(r'(?:=>\s+|^\s*)(/[^\s]+)', deps['stdout'], re.M))
        item['libraries'] = {lib:{'realpath':str(Path(lib).resolve()), 'sha256':digest(lib)} for lib in sorted(libs) if Path(lib).is_file()}
        item['unresolved'] = [line.strip() for line in deps['stdout'].splitlines() if 'not found' in line]
    observed[name] = item
hist = json.loads((ROOT/'build/toolchain/x02-host.json').read_text())
packages = []
for row in hist['native_historical_inventory']:
    pkg = row['paquete']
    proc = command(['dpkg-query','-W','-f=${Status}\t${Version}',pkg])
    version = proc['stdout'].split('\t')[-1] if proc['exit']==0 else None
    packages.append({'package':pkg,'consumers':row['consumidor'],'historical':row['versión'],'observed':version,'state':'missing' if version is None else ('same' if version==row['versión'] else 'different')})
save('host-evidence.json', {'platform':platform.platform(), 'architecture':platform.machine(),'libc':platform.libc_ver(),'executables':observed,'native_packages':packages,'scope':'installed file identities and observed linkage, not distribution identity or authorization'})
# Consulta de la caché npm por la dirección SHA512 exacta, sin red.
cache_roots = [Path('/root/.npm/_cacache/content-v2/sha512'), Path('/home/oai/.npm/_cacache/content-v2/sha512')]
cache_result = []
for row in plan['entries']:
    if row['kind'] != 'npm':
        continue
    h = row['hashes']['sha512']; hits=[]
    for cache in cache_roots:
        p=cache/h[:2]/h[2:4]/h[4:]
        if p.is_file() and not p.is_symlink():
            with p.open('rb') as stream:
                actual=hashlib.file_digest(stream,'sha512').hexdigest()
            hits.append({'path':str(p),'sha512_matches':actual==h,'sha256':digest(p),'size':p.stat().st_size})
    cache_result.append({'file':row['file'],'hits':hits})
save('cache-recovery.json',{'scope':'read only; exact npm SHA512 content addresses; not installation or custody approval','cache_roots':[{'path':str(p),'exists':p.is_dir()} for p in cache_roots], 'rows':cache_result, 'verified':sum(any(h['sha512_matches'] for h in r['hits']) for r in cache_result), 'library':'/Roku/toolchain/x02 path not resolved','network':'no retries under unchanged conditions'})
# Matriz Q02: identidades pendientes y comandos, sin construir ZIP otra vez.
rev='9b99313eb59e4a379f64b201be2e922e60f0bf67'
profile=json.loads((ROOT/'build/profile.json').read_text())
q02=[]
for variant in ('optimized','diagnostic'):
    base=ROOT/'build/manifests'/f'{rev}-{variant}'
    for line in (base/'checksums.sha256').read_text().splitlines():
        sha,name=line.split()
        if name not in ('Bridge.exe','Installer.exe'): continue
        q02.append({'profile':variant,'file':name,'expected_sha256':sha,'revision':rev,'compiler_options':profile['options']+[profile['profiles'][variant]],'references':profile['shared']+profile[name[:-4]],'resource':'Channel.zip with original alias identity' if name=='Installer.exe' else None,'command':['bash','build/recover.sh',rev,variant,'build'],'state':'blocked_not_executed','missing':['qualified dotnet 8.0.428 and compiler hashes','net48 1.0.3 original','qualified bsc 0.73.9 for full recovery entry']})
save('q02-pending.json',q02)
# Q03: contrastar identidades de las fuentes fijadas con las activas.
base=ROOT/'research/worker01/inc-0004'; callback=module(base/'prepare_x01_callback.py')
cb=json.loads((base/'callback-manifest.json').read_text())
cur=json.loads((ROOT/'research/worker01/inc-0006/curpos-manifest.json').read_text())
renew=json.loads((ROOT/'research/worker01/inc-0006/renewal-qualification.json').read_text())
checks={}
for filename, sha in ((callback.PLAYER,cb['source_sha256']),(callback.TASK,cb['task_sha256']),(cur['source'],cur['source_sha256'])):
    checks[filename]={'expected':sha,'active':digest(ROOT/filename),'matches':sha==digest(ROOT/filename)}
# El arnés C# se regenera sólo para comprobar dependencia cruzada de fuentes
# en la nueva revisión, no como prueba funcional.
csbase=ROOT/'research/worker02/inc-0003'; cs=module(csbase/'prepare_directed.py')
prior=json.loads((csbase/'directed-generation.json').read_text())
with tempfile.TemporaryDirectory() as temp:
    generated=cs.generate(Path(temp))
    comparisons={k:{'source_matches':generated[k]['source_sha256']==prior[k]['source_sha256'],'generated_matches':generated[k]['generated_sha256']==prior[k]['generated_sha256'],'compiled':False,'executed':False} for k in ('BridgeDirected','InstallerDirected')}
body=renew['body_fixture']; body_match=hashlib.sha256(body['raw_json'].encode()).hexdigest()==body['sha256']
save('q03-crosswalk.json',{'active_revision':command(['git','-C',str(ROOT),'rev-parse','HEAD'])['stdout'].strip(),'source_identity_checks':checks,'callback_cases':list(cb['expected']),'candidate_RED':sorted(callback.DISCRIMINATING),'curpos_cases':[r['id'] for r in cur['cases']],'lease_cases':[r['id'] for r in renew['cases']],'lease_body_sha_matches':body_match,'csharp':comparisons,'runtime_state':'BLOCKED_X02; no functional execution','curpos_regeneration':'already verified by coordination; not repeated','lease_limits':renew['preconditions']})
print('Evidence written')
