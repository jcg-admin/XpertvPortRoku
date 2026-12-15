"""Modelar fronteras de autoridad y efectos sin instalaciones."""


def evaluate_package_effect(fixture, defective_control):
    """Separar admisión, confirmación y limpieza sin autoridad real."""
    mode = fixture['mode']
    if mode == 'identity':
        identity_match = fixture['expected_id'] == fixture['observed_id']
        return {
            'identity_match': identity_match,
            'admission': identity_match and fixture['valid_zip'],
        }
    if mode == 'evidence':
        return {
            'experimental_pass': fixture['passed'], 'native_qualified': False,
            'productive_budget_approved': False,
        }
    if mode == 'manual':
        return {
            'selection_observed': fixture['source'], 'ota_admitted': False,
            'installation_performed': False,
        }
    if mode == 'configuration':
        return {
            'revision_match': (
                fixture['revision'] == fixture['expected_revision']
            ),
            'configuration_effect': False, 'authority_inferred': False,
        }
    if mode == 'distribution':
        return {
            'distribution_admitted': fixture['distribution_authorized'],
            'distribution_performed': False,
        }
    if mode == 'cleanup':
        return {
            'effect_confirmed': fixture['confirmed'],
            'physical_cleanup': fixture['confirmed'] if defective_control
            else fixture['cleanup_ok'],
            'locator_retained': not fixture['cleanup_ok'],
        }
    if mode in ('authority', 'provisional'):
        authority = (
            fixture['authority'] == 'current' and fixture['revision_match']
        )
        admitted = (
            fixture['valid_zip'] and fixture['manifest_match']
            and fixture['identity_match'] and (defective_control or authority)
        )
        if mode == 'authority':
            return {'ota_admitted': admitted, 'ota_performed': False}
        confirmed = (
            admitted and fixture['confirmation_ok']
            and fixture['selection_current']
            and (defective_control or fixture['prepared'])
        )
        return {
            'provisional_prepared': fixture['prepared'],
            'effect_confirmed': confirmed,
            'selection': 'new' if confirmed else 'previous',
            'physical_cleanup': False,
        }
    raise ValueError(mode)
