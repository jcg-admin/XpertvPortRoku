"""Modelo diagnóstico aislado; sin efectos externos."""

def sem(case, red):
    """Registrar resultado, dueño y efecto por separado; no decidir protocolo."""
    action = case['action']
    current = case['current']
    event = case['event']
    same = all(current.get(k) == event.get(k) for k in ('host', 'generation', 'epoch', 'owner', 'operation'))
    # SID no es identidad universal: el mismo SID puede existir en otro host.
    if action == 'admission':
        return {'admitted': event['positive'], 'sid_known': bool(event['sid']),
                'effect_proven': False if not red else event['positive']}
    if action == 'result':
        return {'result_id': event['operation'], 'positive': event['positive'],
                'current_owner': current['owner'],
                'effect_candidate': event['positive'] and (red or same)}
    if action == 'host':
        return {'target': case['configured_host'] if red else event['host'],
                'sid': event['sid']}
    if action == 'callback':
        # Se observa repetición sin inferir una política de deduplicación.
        return {'provenance_match': same, 'repeat_observed': case['repeat'],
                'effect_candidate': red or same,
                'deduplication_adjudicated': False}
    if action == 'retire':
        return {'local_retired': True, 'remote_request_count': int(red or bool(event['sid'])),
                'remote_confirmed': False}
    if action == 'finish':
        return {'logical_retired': case['logical_retired'],
                'physical_finished': case['logical_retired'] if red else case['physical_finished']}
    if action == 'seek':
        return {'seek_pending': 0 if red or same else case['seek_pending'],
                'foreign_observation': not same}
    raise ValueError(action)
