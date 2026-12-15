"""Modelar selección y reporte de encoder sin procesos externos."""


def evaluate_encoder_selection(fixture, defective_control):
    """Observar argumentos sintéticos, intento, fallback y propietario."""
    preferred_encoders = ('h264_qsv', 'h264_nvenc', 'h264_amf')
    detected = next(
        (candidate for candidate in preferred_encoders
         if candidate in fixture['successful_probes']), 'libx264'
    )
    attempts = []
    candidates = (
        [detected] if detected == 'libx264' else [detected, 'libx264']
    )
    for ordinal, candidate in enumerate(candidates, 1):
        token = (
            candidate if defective_control
            or candidate in preferred_encoders[:2]
            else 'libx264'
        )
        sid = f'SYN-{ordinal}'
        record = {
            'ordinal': ordinal, 'requested': candidate, 'token': token,
            'arguments': ['-c:v', token], 'sid': sid,
            'owner': fixture['owner'], 'epoch': fixture['epoch'],
        }
        attempts.append(record)
        if fixture['outcomes'][ordinal - 1] and fixture['owner_current']:
            return {
                'detected': detected, 'ping_encoder': detected,
                'attempts': attempts,
                'response': {'status': 200, 'encoder': candidate, 'sid': sid},
                'effect_owner': fixture['owner'],
            }
        if not fixture['owner_current']:
            return {
                'detected': detected, 'ping_encoder': detected,
                'attempts': attempts, 'response': None, 'effect_owner': None,
            }
    return {
        'detected': detected, 'ping_encoder': detected, 'attempts': attempts,
        'response': {'status': 502, 'error': 'transcode_fallo'},
        'effect_owner': None,
    }
