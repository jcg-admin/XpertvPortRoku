"""Aplica oráculos discriminantes a las salidas conservadas."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    assert (HERE / 'execution.exit').read_text().strip() == '0'
    assert not (HERE / 'execution.err').read_bytes()
    lines = (HERE / 'execution.log').read_text().splitlines()
    rows = [json.loads(line[1:]) for line in lines if line.startswith('@')]
    expected = []
    bridge = [('positive-then-error', 1, 'sid-a', False, True, 'RUN', 0),
              ('positive-after-error', 2, 'sid-a', True, True, 'RUN', 0),
              ('positive-after-retire', 2, '', False, False, 'STOP', 1),
              ('equal-positive-new-owner', 3, 'sid-a', True, True, 'STOP', 1)]
    for name, plays, sid, playing, owner, control, stops in bridge:
        expected.append(dict(id=name, plays=plays, sid=sid, playing=playing,
                             owner=owner, oldControl=control, stops=stops,
                             playback='PLAYBACK_FAILED', topState='nocodec'))
    expected.extend([
        dict(id='retained-ready', plays=1, currentReady=False,
             url='http://synthetic.invalid/b'),
        dict(id='false-after-retained-ready', plays=1),
        dict(id='true-with-cleared-url', plays=1)])
    tracks = [('equal-observations', 2, 258, 1, 2),
              ('retained-inventory', 2, 258, 1, 2),
              ('reordered-equal-labels', 2, 257, 1, 3),
              ('retired-inventory', 2, 257, 1, 3),
              ('new-owner-observed-empty', 0, -1, -1, 4)]
    for name, count, pid, index, renders in tracks:
        expected.append(dict(id=name, count=count, pid=pid, index=index,
                             renders=renders, target=1))
    expected.append(dict(id='publication-final', count=2, index=1))
    assert rows == expected, (rows, expected)
    markers = ['first', 'equal', 'index-only', 'empty', 'return']
    wanted = [[(2, 0)], [], [(2, 1)], [(0, -1)], [(2, 1)]]
    observed = []
    import re
    for i, marker in enumerate(markers):
        start = lines.index('#' + marker)
        end = lines.index('#' + (markers[i+1] if i < 4 else 'end'))
        values = [tuple(map(int, re.search(r'tracks=\s*(\d+)\s+pickedIdx=\s*(-?\d+)', line).groups()))
                  for line in lines[start+1:end]]
        assert values == wanted[i], (marker, values)
        observed.append({'id': marker, 'publications': values})
    data = {'status': 'PASS_CHARACTERIZATION', 'contracts': [
        {'id': 'RKU-01-B2', 'observations': rows[:4]},
        {'id': 'RKU-02-T5', 'observations': rows[4:7]},
        {'id': 'RKU-02-T6/RKU-03-A2', 'observations': rows[7:12]},
        {'id': 'RKU-02-T7', 'observations': observed,
         'final_control': rows[12]}],
        'limits': ['Eventos inyectados y efectos simulados.',
                   'La publicación PMT aislada recibe entradas preparadas.',
                   'No se acredita causalidad, STOP efectivo ni entrega.']}
    (HERE / 'result.json').write_text(json.dumps(data, indent=2,
                                               ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
