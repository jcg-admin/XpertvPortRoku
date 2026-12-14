import json,tarfile,hashlib,base64,pathlib,io,collections,shutil
p=pathlib.Path.cwd(); repo=p/'recovered/repo'; root=p/'payload'; root.mkdir(mode=0o700)
sha=lambda b:hashlib.sha256(b).hexdigest()
r=json.load(open('npm-complete-receipt.json')); i=json.load(open('npm-inventory.json')); expected={x['payload_path']:x for x in r['packages']}; hist={x['payload_path']:x for x in i['packages'] if x['required_linux_x64']}; assert len(expected)==248 and set(expected)==set(hist)
seen=set();counts={};licenses=collections.Counter(); lifecycle=collections.Counter()
for a in ('xpr-npm-all-originals.tar.gz','xpr-npm-recovered-34.tar.xz'):
 with tarfile.open(a) as t:
  counts[a]=len(t.getmembers())
  for m in t:
   assert m.isfile() and m.name in expected and m.name not in seen; seen.add(m.name); data=t.extractfile(m).read(); e=expected[m.name];h=hist[m.name]
   assert hashlib.sha512(data).hexdigest()==e['sha512']==h['sha512'];assert sha(data)==e['observed_sha256'];assert len(data)==e['size_bytes'];assert all(e[k]==h[k] for k in ('name','version','url','lots'))
   with tarfile.open(fileobj=io.BytesIO(data)) as z:
    pkg=json.load(z.extractfile('package/package.json')); assert pkg['name']==e['name'] and pkg['version']==e['version']; licenses[str(pkg.get('license','absent'))]+=1
    for key in ('preinstall','install','postinstall','prepare'):
     if key in pkg.get('scripts',{}):lifecycle[key]+=1
   dest=root/m.name;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
assert seen==set(expected)
lockresults={}
for lot in ('brs','bsc'):
 src=repo/'build/toolchain'/lot; dst=p/'private'/lot;dst.mkdir(parents=True);
 for n in ('package.json','package-lock.json'):shutil.copyfile(src/n,dst/n)
 lock=json.load(open(src/'package-lock.json'));assert sha((src/'package-lock.json').read_bytes())==i['lockfiles'][f'build/toolchain/{lot}/package-lock.json']
 req={x['url']:x for x in expected.values() if lot in x['lots']}; found=set();excluded=[]
 for path,x in lock['packages'].items():
  if not path:continue
  if 'darwin' in x.get('os',[]) and 'linux' not in x['os']:excluded.append(path);continue
  e=req[x['resolved']];assert x['integrity']=='sha512-'+base64.b64encode(bytes.fromhex(e['sha512'])).decode();assert x['version']==e['version'];found.add(x['resolved'])
 assert found==set(req);lockresults[lot]={'unique':len(found),'excluded':excluded,'lock_sha256':sha((src/'package-lock.json').read_bytes())}
print(json.dumps({'verified':len(seen),'archive_counts':counts,'locks':lockresults,'licenses_declared':dict(licenses),'lifecycle_script_counts':dict(lifecycle)},indent=2))
