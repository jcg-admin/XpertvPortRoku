import hashlib,json,subprocess as sp,tarfile,os
from pathlib import Path,PurePosixPath
r=Path('/mnt/data/xpr-intake-0021');repo=r/'repo';o=Path('/mnt/data/xpr-coord-01/coord-0021');e=o/'evidence';e.mkdir(parents=True,exist_ok=True)
def sha(b):return hashlib.sha256(b).hexdigest()
def dump(p,x):p.write_text(json.dumps(x,indent=2,ensure_ascii=False)+'\n')
def git(*a):return sp.check_output(['git','-C',str(repo),*a])
base='dc8bc37924c147cc3ceeca4de5ad22054a7c01dd';prev='f94d12fa8e9f14a1738ba7db1169cfbf1cab5d75';parenthash='d5acf4d41de79bf8098477f42f8280194c16a6cac3284b2ab2ee6b3a02909564'
sp.run(['git','clone','--no-local','--branch','coord-0020-provisional','/mnt/data/xpr-intake-0020/repo',str(repo)],check=True);assert git('rev-parse','HEAD').decode().strip()==base
git('remote','remove','origin');git('checkout','-b','coord-0021-provisional');git('config','core.hooksPath','.githooks');git('merge-base','--is-ancestor',prev,base)
for i,expected,count in [(9,'adb0424331ceb572102c0908221a29708a91ba6dea43fbe2c58807bde23e8bb2',59)]:
 n=f'{i:04d}';a=r/f'xpr-worker-03-inc-{n}-delta.tar.xz';assert sha(a.read_bytes())==expected
 with tarfile.open(a) as t:
  m={}
  for x in t:
   assert x.isfile() and x.name==PurePosixPath(x.name).as_posix() and not PurePosixPath(x.name).is_absolute() and '..' not in PurePosixPath(x.name).parts and '\\' not in x.name and x.name not in m
   m[x.name]=t.extractfile(x).read()
 h={k:v for v,k in (l.split('  ',1) for l in m['checksums.sha256'].decode().splitlines())};assert len(m)==7 and set(h)==set(m)-{'checksums.sha256'} and all(sha(m[k])==v for k,v in h.items())
 c,d,rc=[json.loads(m[x]) for x in ('checkpoint.json','delta_manifest.json','result_contract.json')];assert sha(m['assignment.json'])==c['assignment_sha256']==rc['assignment_sha256']=='4359f97e10258e0f193bca07bede7fdb4066b2922339af0bae1faaed3238e05a';assert c['authority_sha256']==rc['authority']['sha256']=='18504e7ecfc69b359b990c5b1e175f2cb1b31869c8079dd70ae26684be742326';assert c['delta_manifest_sha256']==sha(m['delta_manifest.json'])
 assert c['integrated_head']=='037c2e137543e379d26672486f69796af0e73fbb' and c['coordination_checkpoint']=='coord-0018' and c['integrated_reference']==rc['integrated_reference']=='xpr-integrated-0016';head=c['git_head'];tree=c['git_tree'];assert head=='e10c7ceab23c132b079ddd6507c147031d2d9b21' and tree=='78032dbe1b9189a6504498bf8781805863d368fa';assert head==d['git_head']==rc['git_head'];assert c['parent_git_head']==d['parent_git_head']==prev and c['parent_archive_sha256']==d['parent_archive_sha256']==parenthash
 bp=r/f'worker-03-inc-{n}.bundle';bp.write_bytes(m[bp.name]);git('bundle','verify',str(bp));refs=git('bundle','list-heads',str(bp)).decode().splitlines();assert len(refs)==1 and refs[0].split()[0]==head;ref=refs[0].split()[1];git('fetch','--no-tags',str(bp),ref+':'+ref);assert git('rev-parse',head+'^{tree}').decode().strip()==tree;assert git('rev-list','--parents',prev+'..'+head).decode().strip()==head+' '+prev
 changes=d['changes'];assert len(changes)==count==len({x['path'] for x in changes});assert set(git('diff','--name-status',prev,head).decode().splitlines())=={'A\t'+x['path'] for x in changes}
 for x in changes:
  p=x['path'];assert x['operation']=='add' and x['before'] is None and p.startswith(f'research/worker03/inc-{n}/') and not (repo/p).exists();mode,kind,blob=git('ls-tree',head,p).decode().split('\t')[0].split();raw=git('show',head+':'+p);assert mode==x['after']['mode'] and blob==x['after']['blob'] and sha(raw)==x['after']['sha256']
 assert git('show',head+':research/worker03/inc-0009/XPR-W03-BUILD-0018-01.md')==Path('/mnt/data/xpr-coord-01/coord-0018/dispatch/XPR-W03-BUILD-0018-01.md').read_bytes();assert git('show',head+':research/worker03/inc-0009/active-revision.json')==Path('/mnt/data/xpr-coord-01/coord-0018/active-revision.json').read_bytes();git('merge','--no-ff','-m',f'Integrate Worker-03 increment {n}\n\nPreserve verified evidence and its original genealogy.',head)
 for x in changes:assert git('show','HEAD:'+x['path'])==git('show',head+':'+x['path'])
 dump(e/f'w03-inc{n}-receipt.json',{'status':'pass','archive_sha256':expected,'parent':prev,'head':head,'tree':tree,'changes':count,'checksums':6,'ownership':'scoped evidence additions; shared changes proposed only','assignment_sha256':c['assignment_sha256']});prev=head;parenthash=expected
 print('PASS',n,count,flush=True)
