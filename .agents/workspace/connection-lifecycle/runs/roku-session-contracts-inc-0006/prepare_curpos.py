"""Prepara observaciones del CurPos real sin imponer un redondeo."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess


ROOT = Path(__file__).resolve().parents[3]
PARENT = '6781410e08fcc51d25013139ad25c068710b0909'
PLAYER = 'XuperTV Roku vmanguangua fixed/components/5ac93.brs'
CASES = [
    ('CP01', 'invalid'), ('CP02', '0'), ('CP03', '1'),
    ('CP04', '3'), ('CP05', '4'), ('CP06', '3.25'),
    ('CP07', '3.5'), ('CP08', '3.75'), ('CP09', '-0.5'),
    ('CP10', '-1'), ('CP11', '2147483647'),
    ('CP12', '2147483648'),
    ('CP13', '2147483647.5'),
]


def prepare(dest):
    source = subprocess.check_output(['git', '-C', str(ROOT), 'show',
                                      f'{PARENT}:{PLAYER}'])
    body = re.search(rb'^function CurPos\(\) as Integer\r?\n.*?'
                     rb'^end function\r?$', source, re.M | re.S).group()
    dest.mkdir(parents=True, exist_ok=False)
    cases = []
    # Un proceso por caso: un desbordamiento no oculta los demás resultados.
    for ident, expression in CASES:
        program = body + (f'\n\nsub Main()\n'
                          f'    p = {expression}\n'
                          '    m.video = {position: p}\n'
                          '    result = CurPos()\n'
                          '    print "@" + FormatJson('
                          f'["{ident}", type(p), p, type(result), result, '
                          'FormatJson({startSec: result})])\n'
                          'end sub\n').encode()
        (dest / f'{ident}.brs').write_bytes(program)
        cases.append({'id': ident, 'input_expression': expression,
                      'sha256': hashlib.sha256(program).hexdigest(),
                      'state': 'prepared_not_executed',
                      'observe': ['input_type', 'input_value', 'return_type',
                                  'return_value', 'serialized_startSec']})
    manifest = {'parent': PARENT, 'source': PLAYER,
                'source_sha256': hashlib.sha256(source).hexdigest(),
                'routine_sha256': hashlib.sha256(body).hexdigest(),
                'cases': cases,
                'scope': 'CurPos source with synthetic m.video.position; '
                         'not native Video/SceneGraph; no rounding policy'}
    (dest / 'manifest.json').write_text(json.dumps(manifest, indent=2)+'\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('destination', type=Path)
    prepare(parser.parse_args().destination)
