"""Verifica los efectos de tres retornos de ServeClient, sin inferir eventos."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    assert (HERE / 'execution.exit').read_text().strip() == '0'
    assert not (HERE / 'execution.err').read_bytes()
    rows = [json.loads(line[1:]) for line in
            (HERE / 'execution.log').read_text().splitlines()
            if line.startswith('@')]
    expected = [('P4-successor', 188, 1, True, True),
                ('P4-failure', 188, 2, True, False),
                ('P4-eof', 564, 2, False, False)]
    assert len(rows) == len(expected)
    for row, (name, accepted, calls, failed, successor) in zip(rows, expected):
        assert row == {'id': name, 'accepted': accepted, 'calls': calls,
                       'consumed': 564, 'error': '', 'inventory': True,
                       'sendFailed': failed, 'successor': successor,
                       'upstreamClosed': True}, row
    result = {'contract': 'RKU-04-P4', 'status': 'PASS_CHARACTERIZATION',
              'observations': rows,
              'limit': ('Dobles de socket, cabeceras y disponibilidad; '
                        'no ejecuta SceneGraph ni RunTsProxy completo. '
                        'El campo error no cambia en estos tres caminos; '
                        'no acredita notificación nativa ni su ausencia global.')}
    (HERE / 'result.json').write_text(json.dumps(result, indent=2,
                                                ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
