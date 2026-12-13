"""Genera unidades y transiciones propuestas a partir de preimágenes verificadas."""
import hashlib,json,os,subprocess
from pathlib import Path
BASE=Path(__file__).resolve().parent
REF=BASE/'recovered/repo'
HEAD='8d7b9184ccb448ec190f3d6b4b0e9a32815e2a0b'
ENV=dict(os.environ,GIT_AUTHOR_NAME='Nestor Monroy',GIT_AUTHOR_EMAIL='46802445+NestorMonroy@users.noreply.github.com',GIT_COMMITTER_NAME='jcg-admin',GIT_COMMITTER_EMAIL='169318663+jcg-admin@users.noreply.github.com')
U=BASE/'units';U.mkdir(exist_ok=True)
def git(root,*args):return subprocess.check_output(['git','-C',str(root),*args],env=ENV)
def sha(raw):return hashlib.sha256(raw).hexdigest()
def dump(path,obj):path.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n')
def desc(root,rev,path):
    result=git(root,'ls-tree',rev,'--',path).decode().strip()
    if not result:return None
    mode,kind,blob=result.split('\t')[0].split();raw=git(root,'cat-file','blob',blob)
    return {'mode':mode,'blob':blob,'size':len(raw),'sha256':sha(raw)}
def commit(root,subject,body):
    git(root,'config','core.hooksPath','.githooks');git(root,'add','-A');git(root,'diff','--cached','--check');git(root,'commit','-m',subject,'-m',body);return git(root,'rev-parse','HEAD').decode().strip()
registered={r['path']:r for p in REF.glob('.agents/workspace/*/manifest.json') for r in json.loads(p.read_text())['artifacts']}
units=[]
for id,folder,subject,body,tests in [
('AP01-AP05','ap','Reconcile explicit provisioning interfaces','Migrate legacy entrypoints and isolate activation by consumer.\nBind executable resolution and preserve historical locks.',{'new':8,'regression':19,'regression_fixture_mode_adapted':True}),
('BLD04','bld04','Delegate historical package admission','Reuse the active W01 target and bind experimental input hashes.\nStage and publish only the exact authorized experimental result.',{'new':11}),
('BLD03-BLD05','pe','Bind managed builds to the shared contract','Reuse W02 staging and output admission; reject malformed metadata.\nPreserve the prior parser identity and exact channel authorization.',{'new':7,'regression':10})]:
    root=BASE/folder; h=commit(root,subject,body); changes=[]
    for row in git(root,'diff','--name-status',HEAD,h).decode().splitlines():
        op,path=row.split('\t');changes.append({'path':path,'operation':op,'before':desc(root,HEAD,path),'after':desc(root,h,path)})
    patch=git(root,'diff','--binary',HEAD,h);(U/(id+'.patch')).write_bytes(patch)
    plan={'id':id,'head':HEAD,'experimental_head':h,'patch_sha256':sha(patch),'changes':changes,'register':[c['path'] for c in changes if c['path'] not in registered],'provenance':'XPR-WORKER-03 / XPR-W03-BUILD-0021-01 / inc-0010','tests':tests,'status':'candidate_not_integrated'}
    dump(U/(id+'.json'),plan);units.append({'id':id,'paths':len(changes),'patch_sha256':sha(patch),'plan_sha256':sha((U/(id+'.json')).read_bytes()),'tests':tests})
# Transitions from CURRENT authority, not old proposed policy.
policy_path='research/workspace-evolution.json';old=(REF/policy_path).read_bytes();assert sha(old)=='51e035d3ebece63cb7692f02fd37b055ca169ef118b47cb70a152788f7f65786'
pol=json.loads(old);import copy
ap=copy.deepcopy(pol)
for r in ap['records']:
    if r['record']['path']=='build/node-tools.sh':
        raw=(BASE/'ap/build/node-tools.sh').read_bytes();r['active']={'size':len(raw),'sha256':sha(raw)}
assert len(ap['records'])==len(pol['records'])
for a,b in zip(ap['records'],pol['records']):
    assert {k:v for k,v in a.items() if k!='active'}=={k:v for k,v in b.items() if k!='active'}
    if a['record']['path']!='build/node-tools.sh':assert a==b
# F02 changes a path already registered (ordinary record); add a specific proposed evolution.
rel='research/worker02/inc-0011/output_contract.py';record=registered[rel]
assert not any(r['id']==record['id'] for r in pol['records'])
raw=git(REF,'show',record['revision']+':'+rel);assert len(raw)==record['size'] and sha(raw)==record['sha256']
new=(BASE/'pe'/rel).read_bytes(); entry={'id':record['id'],'record':record,'effective_revision':record['revision'],'active':{'size':len(new),'sha256':sha(new)},'basis':'Propuesta W03 inc-0010 F02; requiere adjudicacion W02 y Coordinacion'}
pe=copy.deepcopy(pol);pe['records'].append(entry)
combined=copy.deepcopy(ap);combined['records'].append(entry)
trans=[]
import difflib
for name,obj in [('AP-transition',ap),('PE-transition',pe),('combined-policy',combined)]:
    # Retain formatting of exact current policy (indent=2).
    data=(json.dumps(obj,indent=2,ensure_ascii=False)+'\n').encode();(U/(name+'.json')).write_bytes(data)
    if name!='combined-policy':
        patch=''.join(difflib.unified_diff(old.decode().splitlines(True),data.decode().splitlines(True),fromfile='a/'+policy_path,tofile='b/'+policy_path))
        (U/(name+'.patch')).write_text(patch)
    trans.append({'name':name,'before_sha256':sha(old),'after_sha256':sha(data),'records':len(obj['records']),'requires':'external authorization; proposal digest only used for isolated test'})
dump(U/'index.json',{'reference':HEAD,'coordination':'coord-0021','units':units,'transitions':trans,'historical_policy_records_preserved':117,'status':'proposed_not_activated'})
print(json.dumps({'units':units,'transitions':trans},indent=2))
