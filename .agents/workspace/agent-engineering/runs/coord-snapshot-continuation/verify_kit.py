"""Verifica un kit net48 sin ejecutar su ensamblado ni el runner."""
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import sys
import zipfile

repo, kit = map(Path, sys.argv[1:3])
target = 'e8d242c123aec0ffa1beea14b98731f19de253e4'
compiled_product = 'b010ee7ab999ccb9a661de00bf87150fc0b9e497'
sha = lambda b: hashlib.sha256(b).hexdigest()
def git(*args):
    return subprocess.check_output(['git','-C',str(repo),*args])
def raw(p, rev=target):
    return git('show',f'{rev}:{p}')

with zipfile.ZipFile(kit) as archive:
    assert archive.testzip() is None
    names=archive.namelist()
    assert len(names)==len(set(names))
    meta=json.loads(archive.read('native-kit.json'))
    catalog=archive.read('expected-cases.txt')
    cases=catalog.decode().splitlines()
    assert len(cases)==len(set(cases))==meta['case_count']==120
    assert sha(catalog)==meta['catalog_sha256']
    exe=archive.read('DesktopCharacterization.exe')
    assert sha(exe)==meta['executable_sha256']
    pe=struct.unpack_from('<I',exe,0x3c)[0]
    assert exe[:2]==b'MZ' and exe[pe:pe+4]==b'PE\x00\x00'
    runner=archive.read('run_native_characterization.ps1')
    assert sha(runner)==meta['runner_sha256']
    listed={}
    for line in archive.read('checksums.sha256').decode().splitlines():
        expected,name=line.split('  ',1)
        assert name not in listed and sha(archive.read(name))==expected
        listed[name]=expected
    assert set(listed)|{'checksums.sha256'}==set(names)
    assert {n.removeprefix('fixtures/'):listed[n] for n in listed if n.startswith('fixtures/')}==meta['fixtures']

inputs={f'XuperTV Roku vmanguangua fixed/installer/{name}': digest
        for name,digest in meta['source_sha256'].items()}
targets=git('ls-tree','-r','--name-only',target,'tests/desktop').decode().splitlines()
tests=[p for p in targets if p.endswith('.cs')]
previous_tests=[p for p in git('ls-tree','-r','--name-only',compiled_product,'tests/desktop').decode().splitlines() if p.endswith('.cs')]
assert tests == previous_tests
diff=[p for p in [*inputs,*tests,'tests/desktop/compile_net48_characterization.sh']
      if raw(p)!=raw(p,compiled_product)]
sidecar_path='.agents/workspace/agent-engineering/runs/coord-post-milestone/product/desktop-audio-evidence.json'
receipt=json.loads(raw(sidecar_path, compiled_product))['native']
assert receipt['executable_sha256']==sha(exe) and receipt['catalog_sha256']==sha(catalog)
assert receipt['catalog_size']==120 and receipt['native_cases_executed']==0 and receipt['deterministic_rebuild']
print(json.dumps({'target_commit':target,'candidate_base':meta['base_revision'],
 'matching_product_sources':{p:sha(raw(p))==dig for p,dig in inputs.items()},
 'compiler_input_drift':diff, 'csharp_test_inputs':len(tests),
 'runner_matches_target':runner==raw('tests/desktop/run_native_characterization.ps1'),
 'catalog_count':len(cases),'catalog_sha256':sha(catalog),'executable_sha256':sha(exe),
 'fixture_count':len(meta['fixtures']),'checksums_pass':len(listed),'archive_sha256':sha(kit.read_bytes()),
 'native':'NOT_RUN','recompiled':False},ensure_ascii=False,indent=2))
