"""Modelo diagnóstico aislado; sin efectos externos."""

def sta(case, red):
    """Cola determinista sin hilos, GUI, handles o recursos reales."""
    current = case['initial_owner']
    closed = False
    retired = []
    handle_count = 1
    effects = []
    pending = []
    for event in case['events']:
        op = event['op']
        if op == 'queue':
            pending.append((event['owner'], event.get('callback', event['owner'])))
        elif op == 'retire':
            retired.append(current)
            current = None
        elif op == 'replace':
            if current is not None:
                retired.append(current)
            current = event['owner']
        elif op == 'close':
            if current is not None:
                retired.append(current)
            current = None
            closed = True
            handle_count = 0
        elif op == 'drain':
            for owner, callback in pending:
                if red or (not closed and current == owner):
                    effects.append(callback)
                    if closed:
                        handle_count += 1
            pending.clear()
    return {'owner': current, 'retired': retired, 'effects': effects,
            'handles_modelled': handle_count, 'closed': closed, 'queued': len(pending),
            'native_closed': False}
