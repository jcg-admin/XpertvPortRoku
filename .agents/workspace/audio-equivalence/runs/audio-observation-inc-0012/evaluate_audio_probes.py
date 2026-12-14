"""Comprueba observaciones del runtime real; no fabrica respuestas esperadas."""
import argparse
import json
from pathlib import Path
from inspect_audio_transition import section

HERE = Path(__file__).resolve().parent


def rows(log, ids):
    result = {}
    for line in log.read_text().splitlines():
        if not line.startswith('@'):
            continue
        value = json.loads(line[1:])
        case = value['id'].split('-', 1)[0]
        if case in result or case not in ids:
            raise ValueError('Caso duplicado o no autorizado: ' + case)
        result[case] = value
    if list(result) != ids:
        raise ValueError('Observaciones incompletas o desordenadas')
    return result


def pmt_observation(value):
    packet = bytes(value['pmtPacket'])
    if len(packet) != 188 or packet[0] != 0x47:
        raise ValueError('Paquete inválido')
    pmt = section(packet)
    if pmt is None or pmt[0] != 2:
        raise ValueError('PMT inválida o incompleta')
    cursor = 12 + (int.from_bytes(pmt[10:12], 'big') & 4095)
    pids = []
    while cursor < len(pmt) - 4:
        end = cursor + 5 + (int.from_bytes(pmt[cursor+3:cursor+5], 'big') & 4095)
        if end > len(pmt) - 4:
            raise ValueError('Entrada PMT incompleta')
        pids.append(int.from_bytes(pmt[cursor+1:cursor+3], 'big') & 8191)
        cursor = end
    if cursor != len(pmt) - 4:
        raise ValueError('Límite PMT incorrecto')
    tracks = json.loads(value['tracks']) if value['tracks'] else []
    return {'pids': pids, 'report_pids': [t['pid'] for t in tracks],
            'reported': value['reported'], 'selected': value['selected']}


def evaluate(player_log, pmt_log):
    cases = json.loads((HERE / 'audio-contracts.json').read_text())['cases']
    observed = rows(player_log, [c['id'] for c in cases if c['id'][0] == 'A'])
    observed.update({k: pmt_observation(v) for k, v in rows(
        pmt_log, [c['id'] for c in cases if c['id'][0] == 'P']).items()})
    controls = []
    for c in cases:
        if c['kind'] != 'control':
            continue
        expected = c.get('assertions', {k: c[k] for k in
            ('pids', 'report_pids', 'reported', 'selected') if k in c})
        result = observed[c['id']]
        controls.append({'id': c['id'], 'pass': all(result.get(k) == v
                                                   for k, v in expected.items())})
    return {'state': ('observations_for_adjudication' if all(c['pass'] for c in controls)
                      else 'control_failure_not_red'), 'controls': controls,
            'observations': observed,
            'limit': 'Log validation only; qualify runtime separately and adjudicate candidates. No SceneGraph claim.'}


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('player_log', type=Path)
    p.add_argument('pmt_log', type=Path)
    p.add_argument('result', type=Path)
    args = p.parse_args()
    try:
        result = evaluate(args.player_log, args.pmt_log)
    except (OSError, ValueError, KeyError, TypeError, AssertionError) as error:
        p.exit(2, 'Observaciones no admisibles: ' + str(error) + '\n')
    args.result.write_text(json.dumps(result, sort_keys=True, indent=2) + '\n')
    raise SystemExit(0 if result['state'] == 'observations_for_adjudication' else 1)
