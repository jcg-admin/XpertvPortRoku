"""Cualifica identidades documentales y concilia insumos; no instala."""
import importlib.util
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys
import tomllib

from controls import digest

ROOT = Path(os.environ['XPR_TEST_INTEGRATED']).resolve()
FIXTURES = Path(os.environ['XPR_RENDER_FIXTURES']).resolve()
OUT = Path(__file__).resolve().parent


def write(name, data):
    (OUT/name).write_text(json.dumps(data, indent=2, ensure_ascii=False)+'\n')


def main():
    planpath = ROOT/'build/toolchain/x02-lots.json'
    plan = json.loads(planpath.read_bytes())
    lockpath = ROOT/'uv.lock'
    lock = tomllib.loads(lockpath.read_text())
    entries = {x['file']: x for x in plan['entries']}
    lots = ['python_analysis','python_diagnostics','python_docs','ilspy','plantuml']
    missing = [entries[name] for lot in lots for name in plan['lots'][lot]['files']]
    assert len(missing) == len({x['file'] for x in missing}) == 37
    wheels = [x for x in missing if x['kind'] == 'wheel']
    packages = {(p['name'],p['version']):p for p in lock['package']}
    for row in wheels:
        p = packages[(row['package'],row['version'])]
        matches = [w for w in p['wheels'] if w['url'] == row['url']
                   and w['hash'] == 'sha256:'+row['hashes']['sha256']
                   and w['size'] == row['size']]
        assert len(matches) == 1, row['file']
    assert len(wheels) == 35
    write('acquisition-request.json', {'state':'request_only_no_authority_granted',
          'reference':'21c9c8415432e9fa060618cd4348eec351a61644',
          'plan_sha256':digest(planpath.read_bytes()),'lock_sha256':digest(lockpath.read_bytes()),
          'historical_verified':250,'missing':37,'lock_exact_matches':35,
          'root_library_listing':{'pages':2,'matching_names':0,'scope':'direct children only; not proof of global absence'},
          'requested_operations':['acquire exact pinned bytes into private custody','verify original notices and identities'],
          'not_requested_or_granted':['normal installation','shared activation','redistribution'],
          'prioritized_lots':['python_docs','plantuml'],
          'lots':{lot:plan['lots'][lot]['count'] for lot in lots},
          'entries':missing})
    manifest = json.loads((FIXTURES/'fixture-identity.json').read_bytes())
    versions = json.loads((FIXTURES/'diagram-versions.json').read_bytes())
    assert len(versions) == 20 and len({r['id'] for r in versions}) == 20
    versions = [r for r in versions if r['render'] == 'pending']
    assert len(manifest['files']) == len(versions) == 13
    assert manifest['files'] == versions
    files = {p.relative_to(FIXTURES).as_posix() for p in FIXTURES.rglob('*.puml')}
    assert files == {row['path'] for row in versions}
    rows = []
    for row in versions:
        raw = (FIXTURES/row['path']).read_bytes()
        assert digest(raw) == row['sha256']
        rows.append({**row,'bytes_verified':True,'size_bytes':len(raw),'product':None})
    tools = {}
    for name,args in [('java',['-version']),('dot',['-V'])]:
        invoked = Path(shutil.which(name))
        path = invoked.resolve()
        result = subprocess.run([str(invoked),*args],capture_output=True,text=True,check=True)
        tools[name] = {'invoked':str(invoked),'path':str(path),'sha256':digest(path.read_bytes()),
                       'stdout':result.stdout,'stderr':result.stderr,'exit':result.returncode}
    for name in ('python3.12','uv','plantuml'):
        path = shutil.which(name)
        tools[name] = {'available':bool(path),'path':path}
    for name in ('sphinx','furo'):
        tools[name] = {'import_discoverable':importlib.util.find_spec(name) is not None}
    write('documentation-inputs.json', {'status':'source_identity_verified_render_not_executed',
          'candidate_head':manifest['head'],'active_head':'21c9c8415432e9fa060618cd4348eec351a61644',
          'manifest_sha256':digest((FIXTURES/'fixture-identity.json').read_bytes()),
          'version_manifest_sha256':digest((FIXTURES/'diagram-versions.json').read_bytes()),
          'fixtures':rows,'tools':tools,'python':sys.version,'platform':platform.platform(),
          'rendered':0,'sphinx_builds':0,'installation':False,
          'limits':['Java and dot version probes only, not PlantUML compatibility qualification',
                    'Python 3.13 is not evidence of CPython 3.12 ABI equivalence',
                    'No authority for missing original acquisition or installation demonstrated']})


if __name__ == '__main__':
    main()
