"""Verificación estructural y disponibilidad; no sustituye Sphinx/PlantUML."""
import hashlib
import importlib.util
import json
import re
import shutil
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DOC = ROOT / 'doc'
OUT = Path(__file__).resolve().parent


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    rows = json.loads((ROOT/'research/runs/coord-activity-control/diagram-versions.json').read_text())
    assert {x['path'] for x in rows} == {p.relative_to(ROOT).as_posix() for p in DOC.rglob('*.puml')}
    assert len({x['id'] for x in rows}) == len(rows)
    for row in rows:
        path = ROOT/row['path']
        text = path.read_text()
        assert sha(path) == row['sha256'], path
        assert text.count('@startuml') == text.count('@enduml') == 1, path
        if row['render'] == 'pending':
            assert not path.with_suffix('.svg').exists(), path
    refs, missing, toc = [], [], []
    for f in sorted(DOC.rglob('*.rst')):
        raw = f.read_text()
        for match in re.finditer(r':doc:`([^`]+)`', raw):
            s = match.group(1)
            s = s.rsplit('<',1)[-1].rstrip('>').strip()
            target = (DOC/s.lstrip('/') if s.startswith('/') else f.parent/s).with_suffix('.rst')
            refs.append([f.relative_to(ROOT).as_posix(),s])
            if not target.is_file():
                missing.append([str(f), s])
        # Control de entradas simples de toctree; no es un parser RST.
        lines = raw.splitlines()
        for i,line in enumerate(lines):
            if line.strip() != '.. toctree::':
                continue
            for text in lines[i+1:]:
                if not text.strip():
                    continue
                if not text[0].isspace():
                    break
                val = text.strip()
                if val.startswith(':') or val.startswith('..') or '://' in val or val == 'self':
                    continue
                val = val.rsplit('<',1)[-1].rstrip('>').strip()
                if '*' in val:
                    continue
                target = (DOC/val.lstrip('/') if val.startswith('/') else f.parent/val).with_suffix('.rst')
                toc.append([f.relative_to(ROOT).as_posix(),val])
                if not target.is_file():
                    missing.append([str(f),val])
    svgs = []
    for p in sorted(DOC.rglob('*.svg')):
        root = ET.parse(p).getroot()
        assert root.tag.split('}')[-1] == 'svg', p
        svgs.append(dict(path=p.relative_to(ROOT).as_posix(),sha256=sha(p)))
    plan = ROOT/'build/toolchain/x02-lots.json'
    data = json.loads(plan.read_text())
    required = set(data['lots']['python_docs']['files']) | set(data['lots']['plantuml']['files'])
    assert len(required) == 30
    modules = {name: bool(importlib.util.find_spec(name)) for name in ('sphinx','furo','docutils')}
    commands = {name: shutil.which(name) for name in ('sphinx-build','plantuml','java','dot')}
    result = dict(rst=len(list(DOC.rglob('*.rst'))),doc_refs=len(refs),toctree_entries=len(toc),missing=missing,diagram_sources=len(rows),pending_render=sum(r['render']=='pending' for r in rows),existing_svg_xml_valid=len(svgs),existing_svg=svgs,python_version=sys.version.split()[0],modules=modules,commands=commands,priority_originals=len(required),inventory_sha256=sha(plan),sphinx_build='not_executed',plantuml_render='not_executed',scope='Static references, markers, identities and XML only; no RST parser, renderer, native build or install.')
    (OUT/'document-qualification.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    assert not missing, missing
    print(json.dumps({k:v for k,v in result.items() if k not in ('existing_svg','commands')},ensure_ascii=False))


if __name__=='__main__':
    main()
