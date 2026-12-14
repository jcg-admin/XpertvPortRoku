"""Verifica las dos recepciones contra los objetos Git auténticos."""
import hashlib, json, importlib.util, subprocess
from pathlib import Path
D=Path('/mnt/data/xpr-recovery')
N=D/'coord-portal-consolidation'
A=D/'w01-inc-0020'; B=D/'w02-inc-0018'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
read=lambda p:json.loads(p.read_text())
def git(r,*a):return subprocess.check_output(['git','-C',str(r),*a],text=True).strip()
def dump(p,x):p.write_text(json.dumps(x,indent=2,ensure_ascii=False)+'\n')
active=D/'modular-continuity/active/repo'
assert git(active,'rev-parse','HEAD')=='21c9c8415432e9fa060618cd4348eec351a61644'
assert sha(active/'research/workspace-evolution.json')=='0a0f45476d125641de0b3cc5de937b4576235b776f2c42d3ec62a77b7d36f853'
spec=importlib.util.spec_from_file_location('active_workspace',active/'research/workspace.py'); mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
output={}
for idx,W,R,expected in [(1,A,A/'recovered',17),(2,B,B/'private-repo',63)]:
 V=read(next((W/'intake').glob('*verification.json')))
 M=read(W/'extracted/delta_manifest.json') if idx==1 else read(next((W/'intake').glob('*delta-manifest.json')))
 RC=read(W/'extracted/result_contract.json') if idx==1 else read(next((W/'intake').glob('*result-contract.json')))
 head=M['git_head']; parent=M['parent_git_head'] if idx==1 else M['parent_git']; tree=M['git_tree']
 assert git(R,'rev-parse','HEAD')==head and git(R,'rev-parse','HEAD^')==parent and git(R,'rev-parse','HEAD^{tree}')==tree
 assert git(R,'status','--porcelain')==''
 assert int(git(R,'rev-list','--count','HEAD'))==(84 if idx==1 else 79)
 assert len(git(R,'ls-files').splitlines())==(1204 if idx==1 else 912)
 changes=M['changes'] if idx==1 else M['entries']
 actual=git(R,'diff','--name-status','--no-renames',parent,head).splitlines()
 assert len(changes)==expected==len(actual)
 assert set(actual)=={'A\t'+r['path'] for r in changes}
 rows=[]
 for r in changes:
  p=R/r['path']; a=r['after']; h=a['sha256']; size=a['size_bytes'] if idx==1 else a['bytes']; blob=a['blob'] if idx==1 else a['git_blob']; assert sha(p)==h and p.stat().st_size==size and git(R,'rev-parse',head+':'+r['path'])==blob
  if idx==1: assert git(R,'ls-tree',head,r['path']).split()[0]==a['mode']
  try:mod.publishable(r['path']); gate='path_pass'
  except ValueError:gate='held'
  if idx==2:assert gate==r['path_admission']
  rows.append(dict(path=r['path'],size=size,sha256=h,blob=blob,gate=gate,revision=head,disposition=('private_custody_only' if gate=='held' else 'candidate_evidence' if idx==1 else 'filter_pass_not_institutional_incorporation')))
 if idx==1:
  assert sha(W/'extracted/assignment.json')==sha(D/'handover-w01/package/XPR-W01-A0001-assignment.json')==RC['assignment_sha256']; assert RC['authority_sha256']==sha(D/'handover-w01/package/XPR-effective-authority-base-0001.json')
  e=R/'research/worker01/inc-0020'; man=read(e/'manifest.json')['records'];assert len(man)==16
  for x in man:assert sha(R/x['path'])==x['sha256'] and (R/x['path']).stat().st_size==x['size_bytes']
  assert sha(e/'semantic-authority.json')=='b06e5ddf3ef75e8dede25433a12555c7b5cd6f32a977787c0f9a1ce47f12bfd8'
  assert sha(R/'research/worker01/inc-0019/result.json')==read(e/'semantic-authority.json')['evidence']['roku_sha256']
  replay=['boundary.brs','source.json','execution.raw.b64','execution.log','execution.err','execution.exit','result.json','model-result.json'];assert git(R,'status','--porcelain')==''
  outcome={'byte_identical_replay':replay,'contracts':3,'routine_observations':sum(len(c['observations']) for c in read(e/'result.json')['contracts']), 'model_worlds':len(read(e/'model-result.json')['worlds']),'model_effect_states':len(read(e/'model-result.json')['effects']),'native':False}
 else:
  assert M['assignment_sha256']==V['assignment_sha256']==RC['assignment_sha256']==sha(D/'handover-w02/package/XPR-W02-A0001-assignment.json'); assert M['authority_sha256']==V['authority_sha256']==RC['authority_sha256']==sha(D/'handover-w02/package/XPR-effective-authority-base-0001.json')
  assert sha(D/'w02-inc-0017/intake/xpr-worker-02-inc-0017-private-delta.bundle')==V['private_delta']['prerequisite']['sha256']; assert sha(D/'w02-inc-0016/intake/xpr-worker-02-inc-0016-private-recovery.bundle')==V['private_delta']['prerequisite']['ancestor']['sha256']
  e=R/'research/worker02/inc-0018'; replay=W/'replay';pop=read(e/'population.json');assert len(pop)==42
  for x in pop:assert sha(e/'fixtures'/x['file'])==x['sha256']==sha(replay/'fixtures'/x['file']) and (e/'fixtures'/x['file']).stat().st_size==x['bytes']
  same=['population.json','base.json','scan.json','bounded.json','bitbound.json','ZipComposition.cs','zip-results.json','authority-population.json','authority-results.json','concurrency-population.json']; assert all((e/n).read_bytes()==(replay/n).read_bytes() for n in same)
  zipresult=read(replay/'zip-results.json'); auth=read(replay/'authority-results.json'); outcome={'byte_identical_replay':same,'population':42,'zip_stats':zipresult['stats'],'compilations':[{'name':b['name'],'sha256':b['sha256']} for b in zipresult['builds']],'authority_stats':auth['stats'],'concurrency':auth['concurrency'],'resource_samples':len(read(replay/'resources.json')['rows']),'resources_byte_identical':False,'native':False}
 checks=6 if idx==1 else len((e/'checksums.sha256').read_text().splitlines()); assert checks==(6 if idx==1 else 62)
 output[f'worker-{idx:02}']=dict(head=head,parent=parent,tree=tree,commits=int(git(R,'rev-list','--count','HEAD')),files=len(git(R,'ls-files').splitlines()),postimages=expected,checksums=checks,assignment_verified=True,authority_verified=True,originals=[dict(name=p.name,bytes=p.stat().st_size,sha256=sha(p)) for p in sorted((W/'intake').iterdir())],admitted_by_filter=sum(r['gate']=='path_pass' for r in rows),held=sum(r['gate']=='held' for r in rows),replay=outcome,paths=rows)
 assert output[f'worker-{idx:02}']['held']==(0 if idx==1 else 43)
dump(N/'intake-verification.json',output)
print(json.dumps({k:{a:b for a,b in v.items() if a not in ('paths','originals')} for k,v in output.items()},indent=2))
