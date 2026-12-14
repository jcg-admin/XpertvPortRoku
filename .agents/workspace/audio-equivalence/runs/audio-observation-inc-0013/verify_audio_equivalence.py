"""Verifica que solo cambia la codificacion del reporte PMT."""
import argparse
import hashlib
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def verify(stage):
    prior = HERE.parent / 'inc-0012'
    raw = (prior / 'programs/audio-pmt-transition.brs').read_bytes()
    fixed = (stage / 'programs/audio-pmt-transition.brs').read_bytes()
    x = raw.index(b'    print "@" + FormatJson({id: name, reported:')
    y = raw.index(b'\nend sub\nsub Main()', x)
    u = fixed.index(b"    ' Observacion estructurada")
    v = fixed.index(b'\nend sub\nsub Main()', u)
    assert raw[:x] == fixed[:u] and raw[y:] == fixed[v:]
    assert (prior/'programs/audio-choice.brs').read_bytes() == (stage/'programs/audio-choice.brs').read_bytes()
    assert (prior/'audio-contracts.json').read_bytes() == (stage/'audio-contracts.json').read_bytes()
    old = (HERE/'logs/audio-pmt-transition-original.log').read_text().splitlines()
    new = (HERE/'logs/audio-pmt-transition-corrected.log').read_text().splitlines()
    assert len(old) == len(new)
    count = 0
    for before, after in zip(old, new):
        if not after.startswith('@'):
            assert before == after
            continue
        obj = json.loads(after[1:])
        tracks = obj['tracks']
        serialized = json.dumps(tracks, ensure_ascii=False, separators=(',', ':')) if tracks else ''
        assert before == after[:after.rfind(',"tracks":')] + ',"tracks":"' + serialized + '"}'
        count += 1
    assert count == 5
    print('Cinco registros equivalentes; estimulos y rutinas intactos.')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage', type=Path)
    verify(parser.parse_args().stage)
