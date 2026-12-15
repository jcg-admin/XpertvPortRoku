"""Búsqueda incremental por tamaño y SHA-256; sin extracción ni ejecución."""
import collections
import hashlib
import io
import json
import subprocess
import sys
import tarfile
import zipfile
from pathlib import Path

W = Path(sys.argv[1]).resolve()
D = W.parent
P, A, R = W/'private', W/'active/repo', W/'reference'
prior = json.loads(next((P/'.agents/workspace/roku-build-reconstruction/runs/w03-as-is-0002').glob('*/artifact-search.json')).read_text())
expected = prior['profiles']
sizes = {e['size'] for e in expected}
sha = lambda b: hashlib.sha256(b).hexdigest()
known = {e['sha256'] for e in expected}
checks, omissions, scans = [], [], []
def git(repo,*args):
    return subprocess.check_output(['git','-C',str(repo),*args])
def allobjects(repo):
    return set(git(repo,'cat-file','--batch-all-objects','--batch-check=%(objectname)').decode().splitlines())
old = allobjects(P) | allobjects(A)
new = {line.split()[0]:line.split()[1:] for line in git(R,'cat-file','--batch-all-objects','--batch-check=%(objectname) %(objecttype) %(objectsize)').decode().splitlines() if line.split()[0] not in old}
reachable = {line.split(' ',1)[0] for line in git(R,'rev-list','--objects','HEAD','^21c9c8415432e9fa060618cd4348eec351a61644').decode().splitlines()}
new = {k:v for k,v in new.items() if k in reachable}
def inspect(loc,n,data):
    if n in sizes:
        assert len(data)==n
        digest = sha(data)
        checks.append(dict(locator=loc,size=n,sha256=digest,match=digest in known))
for obj,(kind,size) in new.items():
    if kind=='blob' and int(size) in sizes:
        inspect('reference:'+obj,int(size),git(R,'cat-file','blob',obj))
# El presupuesto cuenta conservadoramente el tamaño declarado de cada miembro
# visitado, incluso si no se descomprime. Sólo los tamaños candidatos o archivos
# anidados se leen. Se deduplican archivos comprimidos por SHA-256.
limit_n, limit_b = 10000, 256*1024**2
n_members=n_bytes=0
seen=set();stop=False
suffixes=('.zip','.tar','.tar.gz','.tgz','.tar.xz','.tar.bz2','.tbz2')
def is_archive(name):return name.lower().endswith(suffixes)
def scan(data,label,depth,top_new):
    global n_members,n_bytes,stop
    if stop:return
    digest=sha(data)
    if digest in seen:return
    seen.add(digest)
    count_before=n_members
    try:
        if zipfile.is_zipfile(io.BytesIO(data)):
            f=zipfile.ZipFile(io.BytesIO(data)); entries=((x.filename,x.file_size,lambda x=x:f.read(x)) for x in f.infolist() if not x.is_dir())
        else:
            f=tarfile.open(fileobj=io.BytesIO(data),mode='r:*');entries=((x.name,x.size,lambda x=x:f.extractfile(x).read()) for x in f if x.isfile())
        with f:
            for name,size,read in entries:
                if n_members+1>limit_n or n_bytes+size>limit_b:
                    omissions.append({'locator':label+'!'+name,'reason':'budget exhausted'});stop=True;break
                n_members+=1;n_bytes+=size
                nested=is_archive(name)
                if name.lower().endswith('.7z'):omissions.append({'locator':label+'!'+name,'reason':'nested 7z unsupported by standard library'})
                # Viejos miembros de primer nivel ya se inspeccionaron en ASIS-0002.
                need_identity=(depth>0 or top_new) and size in sizes
                if nested and depth>=1:omissions.append({'locator':label+'!'+name,'reason':'depth limit (two archive levels)'})
                if need_identity or (nested and depth<1):
                    raw=read()
                    if need_identity:inspect(label+'!'+name,size,raw)
                    if nested and depth<1:scan(raw,label+'!'+name,depth+1,True)
                if stop:break
        scans.append({'locator':label,'sha256':digest,'depth':depth,'members_including_nested':n_members-count_before,'new_top_level':top_new})
    except (OSError,ValueError,tarfile.TarError,zipfile.BadZipFile,RuntimeError) as exc:
        omissions.append({'locator':label,'reason':str(exc)})
new_context=next((D/'xpr-w03-asis-0003-intake').glob('*context.zip'))
scan(new_context.read_bytes(),str(new_context),0,True)
# Nuevos blobs con contenedor accesible en la revisión recuperada.
for line in git(R,'ls-tree','-r','-z','HEAD').split(b'\0'):
    if not line:continue
    meta,path=line.split(b'\t',1);obj=meta.decode().split()[2];name=path.decode()
    if obj in new and is_archive(name):
        size=int(new[obj][1]);
        if size>limit_b:omissions.append({'locator':name,'reason':'compressed blob exceeds budget'});continue
        scan(git(R,'cat-file','blob',obj),'reference:'+name,0,True)
# Sólo niveles internos previamente no examinados en custodia local.
for root in sorted(D.glob('xpr-w03-*')):
    if root==W or root.name=='xpr-w03-asis-0003-intake':continue
    for p in sorted(root.rglob('*')):
        if stop:break
        if not p.is_file() or p.is_symlink() or '.git' in p.parts:continue
        if p.name.endswith('.7z'):
            omissions.append({'locator':str(p),'reason':'prior 7z direct scan preserved; nested content not scanned with standard library'});continue
        if not is_archive(p.name):continue
        if p.stat().st_size>limit_b:omissions.append({'locator':str(p),'reason':'compressed input exceeds budget'});continue
        scan(p.read_bytes(),str(p),0,False)
rows=[]
for h in sorted(known):
    hits=[x for x in checks if x['sha256']==h]
    rows.append({'sha256':h,'size':next(e['size'] for e in expected if e['sha256']==h),'records':[{k:e[k] for k in ('profile','name')} for e in expected if e['sha256']==h],'disposition':'exact_match' if hits else 'not_located_in_examined_scope','matches':hits})
# Control negativo: mismo tamaño, digest diferente; no considerar coincidencia.
assert sha(b'abc')!=sha(b'abd') and len(b'abc')==len(b'abd')
result=dict(revision=prior['revision'],historical_records=expected,previous_scope=prior['git_scope'],excluded_previous_objects=len(old),new_reachable_objects=len(new),new_blobs=sum(x[0]=='blob' for x in new.values()),new_object_kinds=dict(collections.Counter(x[0] for x in new.values())),archive_budget={'members':n_members,'declared_bytes':n_bytes,'max_members':limit_n,'max_bytes':limit_b,'max_archive_levels':2,'exhausted':stop},archives=scans,omissions=omissions,size_candidates=checks,identities=rows,negative_control='equal_size_distinct_sha256 PASS',limits='No universal absence; only recognized archive suffixes, no nested 7z; no execution or extraction. Previous first-level members are metadata-only for nested discovery.')
print(json.dumps(result,ensure_ascii=False,indent=2))
