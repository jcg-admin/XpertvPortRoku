"""Separar correlación de eventos, propiedad y efectos sintéticos."""


def correlate_session_event(fixture, defective_control):
    """Observar procedencia y resultado sin adjudicar el protocolo."""
    action = fixture['action']
    current = fixture['current']
    event = fixture['event']
    identity_fields = ('host', 'generation', 'epoch', 'owner', 'operation')
    same_identity = all(
        current.get(field) == event.get(field) for field in identity_fields
    )
    if action == 'admission':
        return {
            'admitted': event['positive'], 'sid_known': bool(event['sid']),
            'effect_proven': event['positive'] if defective_control else False,
        }
    if action == 'result':
        return {
            'result_id': event['operation'], 'positive': event['positive'],
            'current_owner': current['owner'],
            'effect_candidate': event['positive'] and (
                defective_control or same_identity
            ),
        }
    if action == 'host':
        return {
            'target': fixture['configured_host'] if defective_control
            else event['host'], 'sid': event['sid'],
        }
    if action == 'callback':
        return {
            'provenance_match': same_identity,
            'repeat_observed': fixture['repeat'],
            'effect_candidate': defective_control or same_identity,
            'deduplication_adjudicated': False,
        }
    if action == 'retire':
        return {
            'local_retired': True,
            'remote_request_count': int(
                defective_control or bool(event['sid'])
            ),
            'remote_confirmed': False,
        }
    if action == 'finish':
        return {
            'logical_retired': fixture['logical_retired'],
            'physical_finished': (
                fixture['logical_retired'] if defective_control
                else fixture['physical_finished']
            ),
        }
    if action == 'seek':
        return {
            'seek_pending': 0 if defective_control or same_identity
            else fixture['seek_pending'],
            'foreign_observation': not same_identity,
        }
    raise ValueError(action)
