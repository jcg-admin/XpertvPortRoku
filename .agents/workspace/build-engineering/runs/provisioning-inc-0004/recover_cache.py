"""Recupera originales npm de la caché por identidad, sin instalar ni publicar."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import tarfile

ROOT = Path(os.environ['XPR_INTEGRATED']).resolve()
OUT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT / 'build/toolchain'))
from acquire_x02 import verify, safe_path, parent_directory

plan = json.loads((ROOT/'build/toolchain/x02-lots.json').read_text())
cache = json.loads((OUT/'cache-recovery.json').read_text())
rows = {r['file']:r for r in plan['entries']}
payload = Path(sys.argv[1]).absolute()
payload.mkdir(mode=0o700, exist_ok=False)
records = []
for item in cache['rows']:
    hits = [h for h in item['hits'] if h['sha512_matches']]
    if not hits:
        continue
    row = rows[item['file']]
    source = Path(hits[0]['path'])
    dest = safe_path(payload, row['file'])
    with parent_directory(dest, create=True) as parent:
        fd = os.open(dest.name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600, dir_fd=parent)
        with source.open('rb') as original, os.fdopen(fd, 'wb') as target:
            shutil.copyfileobj(original, target)
    check = verify(row, payload)
    assert check and check['sha256']==hits[0]['sha256']
    with tarfile.open(dest, 'r:gz') as tar:
        manifest = tar.getmember('package/package.json')
        assert manifest.isfile() and manifest.size <= 1024*1024
        meta = json.load(tar.extractfile(manifest))
        notices = []
        for member in tar:
            basename = Path(member.name).name.lower()
            if member.isfile() and basename.startswith(('license','licence','copying','notice')) and member.size <= 1024*1024:
                notices.append({'path':member.name, 'size':member.size,'sha256':hashlib.sha256(tar.extractfile(member).read()).hexdigest()})
    records.append({**check, 'sha512':row['hashes']['sha512'], 'fixed_url':row['url'], 'observed_source':'local npm content-addressed cache; URL acquisition not observed', 'package_name':meta.get('name'), 'version':meta.get('version'), 'declared_license':meta.get('license'), 'notice_files':notices,'lots':row['lots'], 'custody':'private_pending_direction_approval', 'installation':'not_executed'})
result={'plan_sha256':hashlib.sha256((ROOT/'build/toolchain/x02-lots.json').read_bytes()).hexdigest(), 'payload_local':str(payload), 'records':records, 'verified':len(records), 'size_bytes':sum(r['size_bytes'] for r in records), 'license_disposition':'not_granted; declarations and notice identities only', 'published_originals':False}
(OUT/'private-custody-receipt.json').write_text(json.dumps(result,indent=2,ensure_ascii=False)+'\n')
print(len(records), result['size_bytes'])
