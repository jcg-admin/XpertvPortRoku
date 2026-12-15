"""Modelar cola de callbacks y retiro sin recursos nativos."""


def evaluate_callback_queue(fixture, defective_control):
    """Observar orden, propiedad y cierre de contadores sintéticos."""
    current_owner = fixture['initial_owner']
    closed = False
    retired = []
    handle_count = 1
    effects = []
    pending = []
    for event in fixture['events']:
        operation = event['op']
        if operation == 'queue':
            pending.append(
                (event['owner'], event.get('callback', event['owner']))
            )
        elif operation == 'retire':
            retired.append(current_owner)
            current_owner = None
        elif operation == 'replace':
            if current_owner is not None:
                retired.append(current_owner)
            current_owner = event['owner']
        elif operation == 'close':
            if current_owner is not None:
                retired.append(current_owner)
            current_owner = None
            closed = True
            handle_count = 0
        elif operation == 'drain':
            for owner, callback in pending:
                if defective_control or (
                    not closed and current_owner == owner
                ):
                    effects.append(callback)
                    if closed:
                        handle_count += 1
            pending.clear()
    return {
        'owner': current_owner, 'retired': retired, 'effects': effects,
        'handles_modelled': handle_count, 'closed': closed,
        'queued': len(pending), 'native_closed': False,
    }
