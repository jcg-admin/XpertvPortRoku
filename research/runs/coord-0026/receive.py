import hashlib,json,subprocess,tarfile,os
from pathlib import Path,PurePosixPath
D=Path('/mnt/data/xpr-intake-0026'); R=D/'repo'; I=D/'incoming'; E=D/'evidence';E.mkdir(exist_ok=True)
sha=lambda b:hashlib.sha256(b).hexdigest()
def g(*a):return subprocess.check_output(['git','-C',str(R),*a])
def j(p):return json.loads(p.read_bytes())
m=j(I/'delta_manifest.json'); p=m['parent_git_head']; h=m['git_head']; assert g('rev-parse',h+'^').decode().strip()==p; assert g('rev-parse',h+'^{tree}').decode().strip()==m['git_tree']; assert sha(Path('/mnt/data/xpr-intake-0022/xpr-worker-01-inc-0012-delta.tar.xz').read_bytes())==m['parent_archive_sha256']; assert sha((I/'assignment.json').read_bytes())=='0b15019584950219676075b26a3c27fac4db784ce10922271594eda174e02767'; assert sha(Path('/mnt/data/xpr-coord-01/coord-0024/dispatch/XPR-W01-BUILD-0024-01.md').read_bytes())==m['build_authority']['sha256']; assert sha(Path('/mnt/data/xpr-coord-0024-delta.tar.xz').read_bytes())==m['integrated_reference']['archive_sha256']; assert g('rev-parse',m['integrated_reference']['head']+'^{tree}').decode().strip()==m['integrated_reference']['tree']
actual={}
for row in g('diff','--name-status','--no-renames','-z',p,h).decode().strip('\0').split('\0')[::2]:pass
s=g('diff','--name-status','--no-renames','-z',p,h).decode().strip('\0').split('\0'); actual=dict(zip(s[1::2],s[::2])); assert len(actual)==168
allowed={'XuperTV Roku vmanguangua fixed/components/Tasks/VodDurTask.brs','doc/channel/duration.rst','doc/channel/reach.rst'}
for c in m['changes']:
 path=c['path']; assert actual[path]=={'add':'A','modify':'M'}[c['operation']]; assert path in allowed or path.startswith('research/worker01/inc-0013/');
 for name,rev in [('before',p),('after',h)]:
  if not c.get(name):continue
  v=c[name]; b=g('show',rev+':'+path); assert sha(b)==v['sha256'] and len(b)==v['size_bytes']; x=g('ls-tree',rev,'--',path).decode().split(); assert x[0]==v['mode'] and x[2]==v['blob']
assert {c['path'] for c in m['changes']}==set(actual)
wr=json.loads(g('show',h+':research/worker01/inc-0013/workspace-record.json')); assert len(wr['records'])==167
for x in wr['records']:
 b=g('show',h+':'+x['path']); assert sha(b)==x['sha256'] and len(b)==x['size_bytes']
g('fsck','--full','--strict')
(E/'w01-inc0013-receipt.json').write_text(json.dumps({'status':'pass','archive_sha256':sha((D/'xpr-worker-01-inc-0013-delta.tar.xz').read_bytes()),'verification_sha256':sha((D/'xpr-worker-01-inc-0013-verification.json').read_bytes()),'head':h,'tree':m['git_tree'],'parent':p,'checksums':6,'postimages':168,'preimages':3,'worker_workspace_records':167,'assignment':'verified','instruction':'verified','ownership':'verified','actual_library_path':'/xpr-worker-01-inc-0013-delta.tar.xz','fsck':'pass'},indent=2)+'\n')
print('Receipt verified')
