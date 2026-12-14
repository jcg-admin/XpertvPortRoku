"""Comprueba el oráculo discriminante y conserva las observaciones."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    assert (HERE / 'execution.exit').read_text().strip() == '0'
    assert not (HERE / 'execution.err').read_bytes()
    rows = [json.loads(line[1:]) for line in
            (HERE / 'execution.log').read_text().splitlines()
            if line.startswith('@')]
    assert len(rows) == 2
    expected = [
        dict(id='P3-valid', accepted=188, calls=1, closed=False,
             consumed=564, inventory=True, pending='GET /current HTTP/1.1',
             sendFailed=True, successor=True),
        dict(id='P3-retired', accepted=564, calls=2, closed=True,
             consumed=564, inventory=True, pending='',
             sendFailed=False, successor=False),
    ]
    assert rows == expected, rows
    result = {'contract': 'RKU-04-P3', 'status': 'PASS',
              'observations': rows,
              'limits': 'Socket y lectura de cabeceras simulados; '
                        'no acredita entrega por red ni aviso al consumidor.'}
    (HERE / 'result.json').write_text(json.dumps(result, indent=2,
                                                 sort_keys=True) + '\n')


if __name__ == '__main__':
    main()
