"""Modelo diagnóstico aislado; sin efectos externos."""

def package(case, red):
    """Oráculo de fronteras; las etiquetas no constituyen autoridad real."""
    mode = case['mode']
    if mode == 'identity':
        return {'identity_match': case['expected_id'] == case['observed_id'],
                'admission': case['expected_id'] == case['observed_id'] and case['valid_zip']}
    if mode == 'evidence':
        return {'experimental_pass': case['passed'], 'native_qualified': False,
                'productive_budget_approved': False}
    if mode == 'manual':
        return {'selection_observed': case['source'], 'ota_admitted': False,
                'installation_performed': False}
    if mode == 'configuration':
        return {'revision_match': case['revision'] == case['expected_revision'],
                'configuration_effect': False, 'authority_inferred': False}
    if mode == 'distribution':
        return {'distribution_admitted': case['distribution_authorized'],
                'distribution_performed': False}
    if mode == 'cleanup':
        return {'effect_confirmed': case['confirmed'],
                'physical_cleanup': case['confirmed'] if red else case['cleanup_ok'],
                'locator_retained': not case['cleanup_ok']}
    if mode in ('authority', 'provisional'):
        authority = case['authority'] == 'current' and case['revision_match']
        admitted = case['valid_zip'] and case['manifest_match'] and case['identity_match']
        admitted = admitted and (red or authority)
        if mode == 'authority':
            return {'ota_admitted': admitted, 'ota_performed': False}
        confirmed = admitted and case['confirmation_ok'] and case['selection_current']
        confirmed = confirmed and (red or case['prepared'])
        return {'provisional_prepared': case['prepared'], 'effect_confirmed': confirmed,
                'selection': 'new' if confirmed else 'previous', 'physical_cleanup': False}
    raise ValueError(mode)
