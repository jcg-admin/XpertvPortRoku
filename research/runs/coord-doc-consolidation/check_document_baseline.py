"""Verifica población, identidades, destinos, referencias y regeneración."""
import csv
import hashlib
import json
import posixpath
import re
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

from build_document_baseline import ACTIVE, SOURCE, main, tree

ROOT=Path(__file__).resolve().parents[3]
BASE=Path(__file__).resolve().parent
DOC=ROOT/'doc/engineering'

def verify():
    baseline=json.loads((BASE/'semantic-baseline.json').read_text())
    with (DOC/'document-disposition.csv').open(encoding='utf8',newline='') as f:
        rows=list(csv.DictReader(f))
    a,b=tree(ROOT,ACTIVE),tree(ROOT,SOURCE)
    assert len(rows)==len({r['path'] for r in rows})==len(a)==len(b)==83
    assert set(a)==set(b)=={r['path'] for r in rows}
    assert len({r['target'] for r in rows})==83
    for r in rows:
        for key,entries in [('active',a),('candidate',b)]:
            assert r[key+'_blob']==entries[r['path']]['blob']
            assert r[key+'_sha256']==entries[r['path']]['sha256']
        assert int(r['size_bytes'])==b[r['path']]['size']
        assert r['review_status']=='proposed_not_authorized'
        assert r['target'].startswith('doc/') and '..' not in Path(r['target']).parts
        if r['diagram_pair']: assert r['diagram_pair'] in b
    assert len(baseline['sections'])==303
    for s in baseline['sections']:
        raw=subprocess.check_output(['git','show',SOURCE+':'+s['path']],cwd=ROOT).decode().splitlines()
        assert 1<=s['line_start']<=s['line_end']<=len(raw)
        assert raw[s['line_start']-1].strip()==s['title']
    def resolve(source,target,kind):
        target=re.sub(r'^.*\s+<([^>]+)>$',r'\1',target).split('#')[0]
        if target.startswith(('http://','https://')): return None
        p=posixpath.normpath('doc/'+target[1:] if target.startswith('/') else posixpath.join(posixpath.dirname(source),target))
        return p+'.rst' if kind=='doc' and not p.endswith('.rst') else p
    original=[]
    for r in baseline['references']:
        p=resolve(r['source'],r['target'],r['role']); assert p is None or p in b,(r,p)
        original.append(p)
    current_refs=[]; rst_files={p.relative_to(ROOT).as_posix() for p in (ROOT/'doc').rglob('*.rst')}
    nav={}
    for f in sorted(rst_files):
        text=(ROOT/f).read_text(); nav[f]=[]
        for role,target in re.findall(r':(doc|download):`([^`]+)`',text):
            p=resolve(f,target,role); assert p is None or (ROOT/p).is_file(),(f,target,p)
            current_refs.append((f,p))
        for m in re.finditer(r'^\s*\.\. (image|figure)::\s+(\S+)',text,re.M):
            p=resolve(f,m.group(2),m.group(1));assert p is None or (ROOT/p).is_file(),(f,p)
            current_refs.append((f,p))
        lines=text.splitlines()
        for i,line in enumerate(lines):
            if line.strip()=='.. toctree::':
                for entry in lines[i+1:]:
                    if not entry.strip(): continue
                    if not entry.startswith(' '): break
                    if entry.strip().startswith(':'): continue
                    dest=resolve(f,entry.strip(),'doc'); assert dest in rst_files,(f,dest)
                    nav[f].append(dest)
    visited=set(); stack=['doc/index.rst']
    while stack:
        p=stack.pop()
        if p in visited:continue
        visited.add(p);stack.extend(nav[p])
    assert visited==rst_files,(rst_files-visited)
    with tempfile.TemporaryDirectory() as t:
        out=Path(t);main(ROOT,out)
        for name,path in [('semantic-baseline.json',BASE/'semantic-baseline.json'),('document-disposition.csv',DOC/'document-disposition.csv'),('document-disposition.rst',DOC/'document-disposition.rst')]:
            assert (out/name).read_bytes()==path.read_bytes(),name
    print(f'Población exacta: {len(rows)}/83; destinos únicos: {len(rows)}')
    print('Identidades activas y candidatas: 166/166')
    print(f'Localizadores: {len(baseline["sections"])}; referencias originales: {len(original)}; pares de diagramas: {len(baseline["diagram_pairs"])}')
    print(f'Referencias actuales comprobadas: {len(current_refs)}; documentos alcanzables: {len(visited)}/{len(rst_files)}')
    print('Regeneración exacta: 3/3; no se acredita análisis RST completo, render ni preservación de una migración.')

if __name__=='__main__': verify()
