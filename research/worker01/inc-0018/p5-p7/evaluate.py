"""Contrasta las trazas observadas con oráculos explícitos y acotados."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main():
    assert (HERE / 'execution.exit').read_text().strip() == '0'
    assert not (HERE / 'execution.err').read_bytes()
    rows = [json.loads(line[1:]) for line in
            (HERE / 'execution.log').read_text().splitlines()
            if line.startswith('@')]
    traces = {
        'successor': ['wait:1', 'accept:first', 'serve:first', 'ready:true',
                      'close:first', 'serve:successor', 'ready:true',
                      'close:successor', 'wait:2', 'accept:later',
                      'serve:later', 'ready:true', 'close:later', 'wait:3',
                      'close:listener'],
        'no-successor': ['wait:1', 'accept:first', 'serve:first',
                         'ready:true', 'close:first', 'wait:2', 'accept:later',
                         'serve:later', 'ready:true', 'close:later', 'wait:3',
                         'close:listener'],
        'stop-with-successor': ['wait:1', 'accept:first', 'serve:first',
                                'ready:true', 'close:first', 'close:listener']}
    expected = [{'id': name, 'trace': trace, 'ready': False,
                 'url': '', 'error': ''} for name, trace in traces.items()]
    for name in ('retired-error', 'generation-error', 'current-empty-error',
                 'current-ready-false'):
        retired = name == 'current-empty-error'
        expected.append({'id': name, 'ownerRetired': retired, 'stop': retired,
                         'control': 'STOP' if retired else 'RUN',
                         'unobserved': ['ready', 'error', 'detectedTracksJson']
                         if retired else [],
                         'plays': [{'url': 'http://synthetic.invalid/direct',
                                    'format': 'ts'}] if retired else [],
                         'inventory': not retired, 'manual': not retired,
                         'target': -1 if retired else 1})
    for name in ('retired-positive', 'generation-positive', 'current-positive'):
        current = name == 'current-positive'
        expected.append({'id': name, 'sid': 'response-sid' if current else
                         'existing', 'playingBridge': current,
                         'plays': [{'url': 'http://synthetic.invalid/hls',
                                    'format': 'hls'}] if current else [],
                         'spinner': not current})
    assert rows == expected, (rows, expected)
    result = {'status': 'PASS_CHARACTERIZATION', 'contracts': [
        {'id': 'RKU-04-P5', 'observations': rows[:3]},
        {'id': 'RKU-04-P6', 'observations': rows[3:7]},
        {'id': 'RKU-01-B1', 'observations': rows[7:]}],
        'limits': ['La detención inyectada no prueba fuga de socket nativa.',
                   'El error vacío fue entregado explícitamente por el arnés.',
                   'PlayUrl registra intención, no reproducción efectiva.']}
    (HERE / 'result.json').write_text(json.dumps(result, indent=2,
                                                ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
