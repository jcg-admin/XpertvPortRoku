"""Inspección de directorios ZIP, sin extracción ni repetición de CRC/versiones."""
from collections import Counter
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import stat
import zipfile

ROOT = Path(__file__).resolve().parents[3]


def inspect(path):
    with zipfile.ZipFile(path) as archive:
        entries = archive.infolist()
        names = [x.filename for x in entries]
        unsafe = [n for n in names if PurePosixPath(n).is_absolute()
                  or '..' in PurePosixPath(n).parts or '\\' in n
                  or re.match(r'^[A-Za-z]:', n)]
        collisions = [k for k, v in Counter(n.rstrip('/').casefold()
                                            for n in names).items() if v > 1]
        links = [e.filename for e in entries
                 if stat.S_ISLNK(e.external_attr >> 16)]
        assert not (unsafe or collisions or links), path
        assert names.count('manifest') == 1, path
        return {'name': path.name, 'sha256': hashlib.sha256(path.read_bytes()).hexdigest(),
                'entries': len(entries), 'unsafe_paths': unsafe,
                'casefold_collisions': collisions, 'symbolic_links': links,
                'root_manifest_count': 1}


if __name__ == '__main__':
    print(json.dumps([inspect(ROOT/n) for n in
          ('XuperTV-v3-fixed.zip', 'XuperTV-vManguangua-fixed.zip')], indent=2))
