"""Admite registros completos de brs y comprueba los contratos dirigidos."""
import argparse
import importlib.util
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location(
    'psi', HERE.parent / 'inc-0012/inspect_audio_transition.py')
psi = importlib.util.module_from_spec(spec)
spec.loader.exec_module(psi)


def rows(folder, name, ids):
    assert (folder / (name + '.exit')).read_text().strip() == '0'
    assert not (folder / (name + '.err')).read_bytes()
    values = [json.loads(line[1:]) for line in
              (folder / (name + '.log')).read_text().splitlines()
              if line.startswith('@')]
    assert [r['id'] for r in values] == ids
    return {v['id']: v for v in values}


def evaluate(folder):
    t = rows(folder, 'transport', ['T01', 'T03', 'T05', 'end'])
    assert t.pop('end') == {'id': 'end', 'remaining': 0,
                           'consumed': 1692, 'failed': False}
    result = {}
    expected = {'T01': ([257, 263], 257), 'T03': ([263, 257], 263),
                'T05': ([263], 263)}
    for k, (inventory, emitted) in expected.items():
        r = t[k]
        packet = bytes(r['packet'])
        assert len(packet) == 188 and packet[0] == 71
        sec = psi.section(packet)  # Incluye verificación de CRC.
        assert sec is not None and sec[0] == 2
        es = 12 + (int.from_bytes(sec[10:12], 'big') & 4095)
        assert es + 5 + (int.from_bytes(sec[es+3:es+5], 'big') & 4095) == len(sec)-4
        pid = int.from_bytes(sec[es+1:es+3], 'big') & 8191
        assert pid == emitted
        report = [track['pid'] for track in r['tracks']]
        assert [track['idx'] for track in r['tracks']] == list(range(len(report)))
        selected = r['selected']
        result[k] = {'pass': report == inventory and 0 <= selected < len(report)
                     and report[selected] == pid,
                     'emitted': pid, 'report': report, 'selected': selected}
    m = rows(folder, 'menu', [f'M{i:02}' for i in range(1, 12)])
    checks = {
        'M01': {'chosen': 'native-a', 'manual': True, 'submode': ''},
        'M02': {'chosen': 'native-b', 'manual': False, 'submode': 'audio'},
        'M03': {'chosen': 'native-b', 'manual': True, 'submode': ''},
        'M04': {'chosen': 'native-b', 'manual': False, 'submode': 'audio'},
        'M05': {'chosen': 'native-b', 'manual': False, 'submode': 'audio'},
        'M06': {'chosen': 'native-b', 'manual': False, 'submode': 'audio'},
        'M07': {'launches': 0, 'manual': False, 'submode': 'audio'},
        'M08': {'launches': 1, 'manual': True, 'submode': '', 'target': 0},
        'M09': {'launches': 0, 'manual': False, 'submode': 'audio'},
        'M10': {'tracks': [{'idx':0,'pid':263,'lang':'spa'},
                           {'idx':1,'pid':257,'lang':'spa'}]},
        'M11': {'chosen': 'native-a', 'manual': True, 'submode': ''},
    }
    for k, expected in checks.items():
        result[k] = {'pass': all(m[k].get(f) == v for f,v in expected.items()),
                     'expected': expected, 'observed': m[k]}
    return {'cases': result, 'passed': sum(r['pass'] for r in result.values()),
            'failed': sum(not r['pass'] for r in result.values()),
            'boundary': 'rutinas reales con dobles de socket, Video y nodos visuales'}


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder', type=Path)
    args = p.parse_args()
    result = evaluate(args.folder)
    print(json.dumps(result, indent=2, sort_keys=True))
    raise SystemExit(1 if result['failed'] else 0)
