"""Comprueba identidad, inventario y referencias; no ejecuta código producto."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
DOC = ROOT / 'doc'


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def check():
    inv = json.loads((HERE / 'source-inventory.json').read_text())
    baseline = inv['baseline']
    source = inv['source_root']
    paths = set(git('ls-tree', '-rz', '--name-only', baseline, source)
                .decode().strip('\0').split('\0'))
    assert paths == {row['path'] for row in inv['files']}
    imports = 0
    for row in inv['files']:
        raw = git('show', baseline + ':' + row['path'])
        assert len(raw) == row['bytes']
        assert digest(raw) == row['sha256']
        assert (ROOT / row['path']).read_bytes() == raw
        if row['extension'] == '.xml':
            xml = ET.fromstring(raw)
            for s in xml.findall('script'):
                uri = s.attrib['uri']
                assert uri.startswith('pkg:/') and source + '/' + uri[5:] in paths
                imports += 1
    assert imports == inv['counts']['xml_script_imports']
    for a in inv['anchors'].values():
        raw = git('show', baseline + ':' + a['path'])
        assert digest(raw) == a['sha256']
        assert a['symbol'].lower() in raw.decode('utf-8-sig').splitlines()[a['line']-1].lower()
    assert git('diff', baseline, '--', source, 'build') == b''
    rows = json.loads((ROOT / 'research/runs/coord-activity-control/diagram-versions.json').read_text())
    assert {r['path'] for r in rows} == {p.relative_to(ROOT).as_posix() for p in DOC.rglob('*.puml')}
    assert len(rows) == len({r['id'] for r in rows})
    for r in rows:
        p = ROOT / r['path']
        text = p.read_text()
        assert digest(p.read_bytes()) == r['sha256']
        assert text.count('@startuml') == text.count('@enduml') == 1
        assert r['render'] != 'pending' or not p.with_suffix('.svg').exists()
    labels, refs, toc, includes = set(), [], [], []
    for p in DOC.rglob('*.rst'):
        text = p.read_text()
        for label in re.findall(r'^\.\. _([^:]+):\s*$', text, re.M):
            assert label not in labels, label
            labels.add(label)
        def verify(value, result, suffix):
            value = value.rsplit('<', 1)[-1].rstrip('>').strip()
            target = DOC / value.lstrip('/') if value.startswith('/') else p.parent / value
            if suffix:
                target = target.with_suffix(suffix)
            assert target.is_file(), (p, value)
            result.append(value)
        for m in re.finditer(r':doc:`([^`]+)`', text):
            verify(m[1], refs, '.rst')
        for m in re.finditer(r'^\s*\.\. (?:literalinclude|include|figure|image)::\s+(.+?)\s*$', text, re.M):
            if '://' not in m[1] and not m[1].startswith('|'):
                verify(m[1], includes, None)
        lines = text.splitlines()
        for i, line in enumerate(lines):
            if line.strip() != '.. toctree::':
                continue
            for entry in lines[i+1:]:
                if not entry.strip():
                    continue
                if not entry[0].isspace():
                    break
                v = entry.strip()
                if v.startswith((':', '..')) or '://' in v or v == 'self' or '*' in v:
                    continue
                verify(v, toc, '.rst')
    return dict(baseline=baseline, source_files_verified=len(paths),
                anchors_verified=len(inv['anchors']), xml_imports=imports,
                rst_documents=len(list(DOC.rglob('*.rst'))),
                doc_refs=len(refs), toctree_entries=len(toc),
                included_files=len(includes), unique_labels=len(labels),
                diagrams=len(rows), source_unchanged=True,
                scope='static_only', sphinx_build='not_executed',
                plantuml_render='not_executed', native_execution='not_executed')


if __name__ == '__main__':
    print(json.dumps(check(), ensure_ascii=False, indent=2))
