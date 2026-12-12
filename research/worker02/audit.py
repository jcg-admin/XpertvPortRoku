"""Concilia identidades, niveles y aristas sin ejecutar ensamblados."""
import collections
import json
from pathlib import Path
import subprocess
import sys

from inspect_pe import ManagedImage, digest

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'research/runs/worker02/inc-0001'
BASE = '1c03939ffd9e06398843fd80c1218ef7a98b277f'
BINARIES = {'Bridge':'XuperTV-Puente-PC.exe',
            'Installer':'XuperTV-Instalador.exe'}


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT)


def read(path):
    return json.loads((ROOT / path).read_bytes())


def write(name, data):
    (OUT / name).write_text(json.dumps(data, ensure_ascii=False, indent=2)+'\n')


def audit(inputs):
    assignment_path = inputs / 'XPR-W02-A0001-assignment(1).json'
    authority_path = inputs / 'XPR-effective-authority-base-0001.json'
    assignment = json.loads(assignment_path.read_bytes())
    authority = json.loads(authority_path.read_bytes())
    assert digest(assignment_path.read_bytes()) == '22d51396372691b5cc5bab60d9794544be12189f2acc906e6439a8548d9a1979'
    assert digest(authority_path.read_bytes()) == assignment['authority']['sha256']
    assert digest((inputs/'XpertvPortRoku.7z').read_bytes()) == assignment['baseline']['sha256']
    git('merge-base','--is-ancestor',BASE,'HEAD')
    assert git('rev-list','--count',BASE).strip() == b'62'
    tracked = git('ls-tree','-r','--name-only','-z',BASE).split(b'\0')[:-1]
    assert len(tracked) == 491
    git('fsck','--full')
    entries = git('show',BASE+':research/checksums.sha256').decode().splitlines()
    for entry in entries:
        sha, path = entry.split('  ',1)
        assert digest(git('show',BASE+':'+path)) == sha, path
    assert len(entries)==448
    refs = authority['repository_references']
    for ref in refs:
        data = git('show',BASE+':'+ref['path'])
        assert len(data)==ref['size_bytes'] and digest(data)==ref['sha256'], ref['path']
        assert git('rev-parse',BASE+':'+ref['path']).decode().strip()==ref['git_blob']
    historical = [authority['historical_manifest'], *authority['historical_instructions'],
                  *authority['historical_evidence']]
    for ref in historical:
        data=(inputs/Path(ref['library_path']).name).read_bytes()
        assert len(data)==ref['size_bytes'] and digest(data)==ref['sha256'],ref['library_path']
    write('baseline-verification.json', dict(baseline=assignment['baseline'],
        manifest_entries=len(entries),authority_references=len(refs),historical_inputs=len(historical),
        assignment_sha256=digest(assignment_path.read_bytes()),authority_sha256=digest(authority_path.read_bytes()),
        checkout_normalization={'CRLF_only_paths':441,'source_archive_unchanged':True},
        historical_inputs_verified=[r['library_path'] for r in historical],git_fsck='passed'))
    base = read('research/runs/exec04/semantics.json')
    overlay = read('research/runs/exec05/desktop.json')
    managed = read('research/runs/managed.json')['historical']
    images = {k:ManagedImage((ROOT/f).read_bytes()) for k,f in BINARIES.items()}
    records=[]; seen=set(); levels=collections.Counter(); groups=collections.Counter()
    for row in assignment['method_population']:
        key, token = row['component'], row['token']
        assert (key,token) not in seen; seen.add((key,token))
        record=base[key]['methods'][token]
        delta=overlay[key]['delta'].get(token,{})
        raw=images[key].method(token)
        assert row['artifact_sha256']==digest(images[key].data)==base[key]['input']
        assert row['cil_sha256']==record['cil']==raw['body_sha256']
        assert row['signature']==record['signature']
        assert raw['name']==row['signature'].split('::')[-1].split('(')[0].split('@')[0]
        assert raw['rva']==managed[key]['methods'][row['signature']]['rva']
        level=delta.get('level',record['level'])
        assert row['level_at_baseline']==level
        contract=delta.get('contract_C',record['contract_C'])
        assert contract==row['contract_at_baseline']
        if level==6 and contract.startswith('research/'):
            assert (ROOT/contract).is_file() and (ROOT/contract).stat().st_size>0
        levels[key,level]+=1; groups[key,row['group'],level]+=1
        records.append({**row,'binary_observation':raw,'level_effective':level,
            'historical_evidence':contract,'current_execution':'CIL identity verified; functional not rerun',
            'callers':record['callers'],'calls':record['calls'],'fields':record['fields'],
            'conditions':record['conditions'],'exception_regions':record['exceptions'],
            'parameters':record['parameters'],'resource_call_indexes':record['resource_calls'],
            'AB':record['AB'],'BC':record['BC'],'BD':delta.get('BD',overlay[key]['audio_BD'].get(token,{}).get('BD')),
            'continuity':'run discriminating .NET harness for group' if level==5 else 'rerun historical L6 contract on exact candidate'})
    assert levels=={('Bridge',5):57,('Bridge',6):19,('Installer',5):73,('Installer',6):15}
    assert len(records)==164 and sum(len(i.rows) for i in images.values())>0
    assert all(images[k].rows[6]==len(base[k]['methods']) for k in images)
    write('method_contracts.json',{'rows':records,'levels':{f'{k}-L{l}':n for (k,l),n in levels.items()},
        'promotions':0,'qualification':'identidad binaria directa; firmas contrastadas con matriz; no decodificación independiente de firmas completas',
        'source_representations':'A/B/B-R/C/D preserved as recovered references; D object and private decompilation unavailable'})
    write('flow_inventory.json',{'groups':[{'component':k,'group':g,'level':l,'methods':n} for (k,g,l),n in sorted(groups.items())],
        'method_graph':'method_contracts.json: callers, calls, fields, exceptions, conditions',
        'historical_edges':sum(len(r['calls']) for r in records),'group_count':len({(k,g) for k,g,l in groups})})
    print(f'{len(entries)} manifest entries; {len(refs)} authority refs; {len(historical)} historical inputs; {len(records)} CIL bodies')
    print(dict(levels))


if __name__=='__main__':
    audit(Path(sys.argv[1]))
