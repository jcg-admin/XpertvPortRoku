"""Modelo diagnóstico aislado; sin efectos externos."""

def encoder(case, red):
    """Modelo de selección, intentos y respuesta propuesta, no ejecución."""
    detected = next((c for c in ('h264_qsv', 'h264_nvenc', 'h264_amf')
                     if c in case['successful_probes']), 'libx264')
    attempts = []
    candidates = [detected] if detected == 'libx264' else [detected, 'libx264']
    for ordinal, candidate in enumerate(candidates, 1):
        token = candidate if red or candidate in ('h264_qsv', 'h264_nvenc') else 'libx264'
        sid = f'SYN-{ordinal}'
        record = {'ordinal': ordinal, 'requested': candidate, 'token': token,
                  'arguments': ['-c:v', token], 'sid': sid,
                  'owner': case['owner'], 'epoch': case['epoch']}
        attempts.append(record)
        if case['outcomes'][ordinal-1] and case['owner_current']:
            return {'detected': detected, 'ping_encoder': detected,
                    'attempts': attempts, 'response': {'status': 200,
                    'encoder': candidate, 'sid': sid}, 'effect_owner': case['owner']}
        if not case['owner_current']:
            return {'detected': detected, 'ping_encoder': detected,
                    'attempts': attempts, 'response': None, 'effect_owner': None}
    return {'detected': detected, 'ping_encoder': detected, 'attempts': attempts,
            'response': {'status': 502, 'error': 'transcode_fallo'}, 'effect_owner': None}
