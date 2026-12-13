import hashlib,json,subprocess as sp,tarfile
from pathlib import Path,PurePosixPath
r=Path('/mnt/data/xpr-intake-0020'); repo=r/'repo'; o=Path('/mnt/data/xpr-coord-01/coord-0020'); (o/'evidence').mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
def dump(p,x):p.write_text(json.dumps(x,indent=2,ensure_ascii=False)+'\n')
def git(*a):return sp.check_output(['git','-C',str(repo),*a])
prev='c52648c3d58fc224db22ec9c96d09a601068f5f4';head='fe9a883e8cad53415a716e5a06559ab9873a16ac';tree='d562653b0531f8cbb41d21b80ad9595938bbf788'; base='0f999304ca36d5ac69a0076d340df5059efc8027';expected='35f61e08058f7a3c6d669438c3d6e7c57a1451cfdfd372a357ef6583969dd979';a=r/'xpr-worker-01-inc-0011-delta.tar.xz';assert sha(a.read_bytes())==expected
with tarfile.open(a) as t:
 m={}
 for e in t:
  assert e.isfile() and e.name==PurePosixPath(e.name).as_posix() and not PurePosixPath(e.name).is_absolute() and '..' not in PurePosixPath(e.name).parts and '\\' not in e.name and e.name not in m
  m[e.name]=t.extractfile(e).read()
h={k:v for v,k in (l.split('  ',1) for l in m['checksums.sha256'].decode().splitlines())};assert len(m)==7 and set(h)==set(m)-{'checksums.sha256'} and all(sha(m[k])==v for k,v in h.items())
c,d,rc,ass=[json.loads(m[x]) for x in ('checkpoint.json','delta_manifest.json','result_contract.json','assignment.json')];assert sha(m['assignment.json'])==c['assignment_sha256']==rc['assignment_sha256']=='0b15019584950219676075b26a3c27fac4db784ce10922271594eda174e02767';assert c['authority_sha256']==rc['authority_sha256']=='18504e7ecfc69b359b990c5b1e175f2cb1b31869c8079dd70ae26684be742326'
for j in (c,d,rc):
 assert j['parent_git_head']==prev and j['git_head']==head and j['git_tree']==tree and j['parent_archive_sha256']==sha(Path('/mnt/data/xpr-intake-0017/xpr-worker-01-inc-0010-delta.tar.xz').read_bytes())
 assert j['build_authority']==c['build_authority']
assert m['assignment.json']==Path('/mnt/data/xpr-coord-01/coord-0002/contracts/direction/XPR-W01-A0001-assignment.json').read_bytes()
assert all(j['integrated_reference']==c['integrated_reference'] for j in (d,rc))
assert c['integrated_reference']['archive_sha256']==sha(Path('/mnt/data/xpr-coord-0017-delta.tar.xz').read_bytes())
assert c['integrated_reference']['head']=='74992ee0e19e53abe13d359ea3be6316f422666b'
assert c['integrated_reference']['tree']=='26fe6a0e70e7bd64669b3ba5eb3da7996934b44b'
assert sha((r/'xpr-worker-01-inc-0011-verification.json').read_bytes())=='3ef87e7aa65029deb2a8edadb91d3cf51cc1b24477f47711cae085373a43aa5e'
assert set(rc['products'].values())=={x['path'] for x in d['changes']}
assert c['build_authority']['sha256']==sha(Path('/mnt/data/xpr-coord-01/coord-0017/dispatch/XPR-W01-BUILD-0017-01.md').read_bytes())
sp.run(['git','clone','--no-local','--branch','coord-0019-provisional','/mnt/data/xpr-intake-0019/repo',str(repo)],check=True);assert git('rev-parse','HEAD').decode().strip()==base
git('remote','remove','origin');git('checkout','-b','coord-0020-provisional');git('config','core.hooksPath','.githooks');git('merge-base','--is-ancestor',prev,base)
bp=r/'worker-01-inc-0011.bundle';bp.write_bytes(m[bp.name]);git('bundle','verify',str(bp));refs=git('bundle','list-heads',str(bp)).decode().splitlines();assert len(refs)==1 and refs[0].split()[0]==head;ref=refs[0].split()[1];git('fetch','--no-tags',str(bp),ref+':'+ref);assert git('rev-parse',head+'^{tree}').decode().strip()==tree;assert git('rev-list','--parents',prev+'..'+head).decode().strip()==head+' '+prev
changes=d['changes'];assert len(changes)==24 and len({x['path'] for x in changes})==24;assert set(git('diff','--name-status',prev,head).decode().splitlines())=={x['operation'][0].upper()+'\t'+x['path'] for x in changes}
for x in changes:
 p=x['path'];assert (x['operation']=='add' and p.startswith('research/worker01/inc-0011/') and not (repo/p).exists()) or (p=='doc/channel/reach.rst' and x['operation']=='modify' and git('show',base+':'+p)==git('show',prev+':'+p))
 for key,rev in [('before',prev),('after',head)]:
  if x[key] is None:continue
  mode,kind,blob=git('ls-tree',rev,p).decode().split('\t')[0].split();raw=git('show',rev+':'+p);assert mode==x[key]['mode'] and blob==x[key]['blob'] and sha(raw)==x[key]['sha256'] and len(raw)==x[key]['size_bytes']
git('merge','--no-ff','-m','Integrate Worker-01 increment 0011\n\nPreserve verified evidence and its original genealogy.',head)
for x in changes:assert git('show','HEAD:'+x['path'])==git('show',head+':'+x['path'])
dump(o/'evidence'/'w01-inc0011-receipt.json',{'status':'pass','archive_sha256':expected,'parent':prev,'head':head,'tree':tree,'changes':24,'checksums':6,'ownership':'pass','assignment_sha256':c['assignment_sha256'],'build_authority':c['build_authority']})
print('PASS 24 postimages, one preimage, 6 checksums')
