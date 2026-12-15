"""Búsqueda dirigida por identidad fijada, sin ejecutar ni extraer binarios."""
from pathlib import Path
from collections import defaultdict
import hashlib,json,subprocess,zipfile,tarfile,ctypes,ctypes.util
B=Path(__file__).resolve().parents[1]
R=B/'repo'; A=B/'active/repo'; O=B/'observations'; D=Path('/mnt/data')
sha=lambda b:hashlib.sha256(b).hexdigest()
filehash=lambda p:hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
def git(repo,*args):return subprocess.check_output(['git','-C',str(repo),*args])
expected=[]
for p in sorted((B/'prior-context/candidate/build/manifests').glob('9b99313*/build-manifest.json')):
 m=json.loads(p.read_text()); assert m['revision']=='9b99313eb59e4a379f64b201be2e922e60f0bf67'
 checks={name:h for h,name in (line.split(maxsplit=1) for line in p.with_name('checksums.sha256').read_text().splitlines())}
 for name,x in m['artifacts'].items():
  assert checks[name]==x['sha256']; expected.append({'profile':m['configuration'],'name':name,'size':x['bytes'],'sha256':x['sha256'],'revision':m['revision'],'tree':m['tree'],'manifest_locator':str(p.relative_to(B)),'manifest_sha256':filehash(p),'checksums_sha256':filehash(p.with_name('checksums.sha256')),'sbom_sha256':filehash(p.with_name('sbom.cdx.json')),'validation_sha256':filehash(p.with_name('validation-report.json'))})
sizes={x['size'] for x in expected}; digests={x['sha256'] for x in expected}; hits=[]; checked=[]; scope=[]; errors=[]
def inspect(loc,n,data):
 if n not in sizes:return
 h=sha(data); row={'locator':loc,'size':n,'sha256':h,'match':h in digests};checked.append(row)
 if h in digests:hits.append(row)
for repo in [R,A]:
 obj=git(repo,'cat-file','--batch-all-objects','--batch-check=%(objectname) %(objecttype) %(objectsize)').decode().splitlines(); paths={}
 for line in git(repo,'rev-list','--objects','--all').decode().splitlines():
  ss=line.split(' ',1);paths[ss[0]]=ss[1] if len(ss)>1 else None
 count=0
 for line in obj:
  h,k,s=line.split(); n=int(s)
  if k=='blob' and n in sizes:
   count+=1; inspect(f'{repo.name}:{git(repo,"rev-parse","HEAD").decode().strip()}:{h}:{paths.get(h)}',n,git(repo,'cat-file','blob',h))
 scope.append({'repository':str(repo.relative_to(B)),'objects':len(obj),'blobs':sum(' blob ' in x for x in obj),'size_candidates':count})
# Examinar archivos de custodia existentes en la sesión, no directorios ajenos.
roots=[p for p in D.iterdir() if p.name.startswith('xpr-w03-') and p!=B]; seen=set(); archive_count=0; member_count=0; raw_count=0
# Lectura de 7z mediante libarchive local, sólo miembros del tamaño requerido.
lib=ctypes.CDLL(ctypes.util.find_library('archive'))
for fn,rest,args in [('archive_read_new',ctypes.c_void_p,[]),('archive_read_support_filter_all',ctypes.c_int,[ctypes.c_void_p]),('archive_read_support_format_all',ctypes.c_int,[ctypes.c_void_p]),('archive_read_open_filename',ctypes.c_int,[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_size_t]),('archive_read_next_header',ctypes.c_int,[ctypes.c_void_p,ctypes.POINTER(ctypes.c_void_p)]),('archive_entry_pathname',ctypes.c_char_p,[ctypes.c_void_p]),('archive_entry_size',ctypes.c_longlong,[ctypes.c_void_p]),('archive_entry_filetype',ctypes.c_uint,[ctypes.c_void_p]),('archive_read_data',ctypes.c_ssize_t,[ctypes.c_void_p,ctypes.c_void_p,ctypes.c_size_t]),('archive_read_data_skip',ctypes.c_int,[ctypes.c_void_p]),('archive_read_free',ctypes.c_int,[ctypes.c_void_p])]:
 f=getattr(lib,fn);f.restype=rest;f.argtypes=args
for root in roots:
 for p in root.rglob('*'):
  if not p.is_file() or p.is_symlink() or '.git' in p.parts: continue
  raw_count+=1; n=p.stat().st_size
  if n in sizes:inspect(str(p.relative_to(D)),n,p.read_bytes())
  if not p.name.lower().endswith(('.zip','.tar.xz','.tar.gz','.7z','.tgz','.tar')):continue
  h=filehash(p)
  if h in seen:continue
  seen.add(h);archive_count+=1
  try:
   if p.name.lower().endswith('.zip'):
    with zipfile.ZipFile(p) as z:
     for i in z.infolist():
      if i.is_dir():continue
      member_count+=1
      if i.file_size in sizes:inspect(str(p.relative_to(D))+'!'+i.filename,i.file_size,z.read(i))
   elif p.name.lower().endswith('.7z'):
    a=lib.archive_read_new();lib.archive_read_support_filter_all(a);lib.archive_read_support_format_all(a)
    try:
     if lib.archive_read_open_filename(a,bytes(p),65536)<0:raise ValueError('archive open failed')
     ent=ctypes.c_void_p()
     while True:
      status=lib.archive_read_next_header(a,ctypes.byref(ent))
      if status==1:break
      if status<0:raise ValueError('header failed '+str(status))
      name=lib.archive_entry_pathname(ent).decode(errors='replace');n=lib.archive_entry_size(ent)
      if lib.archive_entry_filetype(ent)==0o100000:
       member_count+=1
       if n in sizes:
        buf=ctypes.create_string_buffer(n);offset=0
        while offset<n:
         k=lib.archive_read_data(a,ctypes.byref(buf,offset),n-offset)
         if k<=0:raise ValueError('incomplete member')
         offset+=k
        inspect(str(p.relative_to(D))+'!'+name,n,buf.raw)
      lib.archive_read_data_skip(a)
    finally:lib.archive_read_free(a)
   else:
    with tarfile.open(p) as t:
     for i in t:
      if not i.isfile():continue
      member_count+=1
      if i.size in sizes:inspect(str(p.relative_to(D))+'!'+i.name,i.size,t.extractfile(i).read())
  except Exception as e:errors.append({'path':str(p.relative_to(D)),'error':str(e)})
for row in expected:
 row['byte_matches']=[x['locator'] for x in hits if x['sha256']==row['sha256']]; row['disposition']='exact_bytes_located' if row['byte_matches'] else 'not_located_in_examined_scope'
result={'revision':expected[0]['revision'],'profiles':expected,'distinct_expected_sha256':len(digests),'git_scope':scope,'custody_scope':{'roots':[p.name for p in roots],'raw_files':raw_count,'distinct_archives':archive_count,'regular_archive_members':member_count,'archive_errors':errors,'nested_archives_not_recursively_scanned':True},'candidate_size_matches':checked,'exact_identity_matches':hits,'limits':['No ejecución de binarios ni reconstrucción.','Los bundles locales ya están representados por la genealogía Git recuperada.','No se acredita inexistencia universal ni recuperación material mediante registros.']}
(O/'artifact-search.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({k:result[k] for k in ['distinct_expected_sha256','git_scope','custody_scope','exact_identity_matches']},ensure_ascii=False,indent=2));print('size candidates',len(checked))
