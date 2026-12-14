"""Verifica oráculos independientes del resultado capturado."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    assert (HERE / 'execution.exit').read_text().strip() == '0'
    assert not (HERE / 'execution.err').read_bytes()
    rows = [json.loads(line[1:]) for line in
            (HERE / 'execution.log').read_text().splitlines()
            if line.startswith('@')]
    expected = [dict(id='bridge-start', launches=0, pending=0, startSec=13)]
    for name, launches, owner, pending, seek, state, variant in [
            ('positive-before-playing', 1, True, 0, -777, 'LOADING', 0),
            ('fallback-retired', 1, False, 31, -777, 'LOADING', 1),
            ('direct-launched', 2, False, 31, -777, 'LOADING', 1),
            ('retired-positive', 2, False, 31, -777, 'LOADING', 1),
            ('foreign-playing', 2, False, 0, 31, 'PLAYING', 1),
            ('current-playing', 2, False, 0, -777, 'PLAYING', 1)]:
        expected.append(dict(id=name, generation=8, variant=variant,
                             launches=launches, owner=owner, pending=pending,
                             seek=seek, state='PLAYBACK_'+state,
                             oldControl='RUN' if owner else 'STOP',
                             sid='sid-a' if owner else '',
                             stops=0 if owner else 1))
    for name, count, index, pid, label, renders in [
            ('initial-unknown', -1, -1, -1, '', 0),
            ('old-observed', 2, 1, 257, 'original', 1),
            ('new-owner-retained', 2, 1, 257, 'original', 1),
            ('retired-event', 2, 1, 257, 'original', 1),
            ('pid-reused', 2, 1, 257, 'replacement', 2),
            ('nonempty-unselected', 2, -1, -1, '', 3),
            ('empty-invalid-index', 2, -1, -1, '', 3),
            ('observed-empty', 0, -1, -1, '', 4),
            ('content-reappears', 2, 1, 257, 'replacement', 5),
            ('launch-unknown', -1, 0, -1, '', 5)]:
        expected.append(dict(id=name, count=count, index=index, pid=pid,
                             label=label, renders=renders, target=1))
    expected.append(dict(id='retirement-control', old='STOP', current='STOP',
                         owner=False, serial=2))
    assert rows == expected, (rows, expected)
    result = {'status': 'PASS_CHARACTERIZATION', 'contracts': [
        {'id': 'RKU-01-B3', 'obligations': ['SEM-01', 'SEM-05'],
         'observations': rows[:7]},
        {'id': 'RKU-02-T8/RKU-03-A3', 'obligations': ['SEM-02', 'SEM-03'],
         'observations': rows[7:]}],
        'limits': ['Fallback programado y LaunchVodStream invocado explícitamente; '
                   'no se ejecuta el timer ni PlayUrl productivo.',
                   'El evento de nodo ajeno es inyectado; no se acredita '
                   'procedencia nativa, STOP efectivo ni selección audible.',
                   'Reinicio de video.seek a -777 entre dos callbacks es '
                   'instrumentación para detectar una escritura adicional.']}
    (HERE / 'result.json').write_text(json.dumps(result, indent=2,
                                               ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
