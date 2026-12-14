"""Registra postimágenes candidatas preservando registros históricos."""
import hashlib
import json
import subprocess
from pathlib import Path

ROOT=Path(__file__).resolve().parents[3]
BASE='fca80534b8c85a98a1cda45698944fa412357d67'

def git(*args):
    return subprocess.check_output(['git','-C',str(ROOT),*args])

def ident(raw):
    return dict(size=len(raw),sha256=hashlib.sha256(raw).hexdigest())

def dump(path,data):
    path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')

head=git('rev-parse','HEAD').decode().strip()
policy_path=ROOT/'research/workspace-evolution.json'
policy=json.loads(policy_path.read_text())
manifest_path=ROOT/'.agents/workspace/build-engineering/manifest.json'
manifest=json.loads(manifest_path.read_text())
entries={r['id']:r for r in policy['records']}
relocs=policy['document_relocations']
changed=git('diff','--name-only','--no-renames','--diff-filter=ACMRT',BASE,head).decode().splitlines()
assert all(x.startswith(('doc/','research/')) for x in changed),changed
assert not set(changed)&{'research/workspace-evolution.json'}
changed_set=set(changed)
updated=added=0
for loc in relocs.values():
    if loc['target'] in changed_set:
        loc['active']=ident((ROOT/loc['target']).read_bytes())
for file in sorted((ROOT/'.agents/workspace').glob('*/manifest.json')):
    for item in json.loads(file.read_text())['artifacts']:
        p=item['path']; target=relocs.get(p,{}).get('target',p)
        if target not in changed_set:
            continue
        active=ident((ROOT/target).read_bytes())
        entry=entries.get(item['id'])
        if entry:
            assert entry['record']==item
            entry['active']=active
            entry['basis']='NET 0.2.0 candidate evolution; preserve original record and revision'
            updated+=1
        else:
            assert ident(git('show',item['revision']+':'+p))==dict(size=item['size'],sha256=item['sha256']),p
            entry=dict(id=item['id'],record=item,effective_revision=item['revision'],active=active,basis='NET 0.2.0 candidate evolution; original exact historical identity preserved')
            policy['records'].append(entry);entries[item['id']]=entry;added+=1
ids={r['id'] for r in manifest['artifacts']}
for path in changed:
    raw=git('show',head+':'+path)
    assert raw==(ROOT/path).read_bytes()
    id_='build-engineering/coord-portal-evolution/'+path
    assert id_ not in ids
    manifest['artifacts'].append(dict(id=id_,path=path,type=Path(path).suffix.lstrip('.') or 'text',role='NET evolution evidence and coordination control',**ident(raw),provenance='XPR-COORD-PORTAL-0001 0.2.0',revision=head,status='verified_local_identity',disposition='PRESERVED_AS_EVIDENCE',location=path,recovery='git show '+head+':'+path,access='public'))
    if path.startswith('doc/') and path not in manifest['target_authorities']:
        manifest['target_authorities'].append(path)
dump(policy_path,policy);dump(manifest_path,manifest)
print(json.dumps(dict(new_records=len(changed),previous_policy_entries_updated=updated,new_historical_entries=added,candidate_policy_sha256=ident(policy_path.read_bytes())['sha256'])))
