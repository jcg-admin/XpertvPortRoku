"""Evaluar identidad compuesta y cobertura discriminante sintética."""


def evaluate_method_identity(fixture, defective_control):
    """Contrastar identidad y capacidad de distinguir observaciones."""
    identity_fields = (
        'artifact_sha256', 'component', 'token', 'signature', 'cil_sha256'
    )
    reference = fixture['reference']
    observed = fixture['observed']
    if defective_control:
        same_identity = reference['token'] == observed['token']
        discriminates = True
    else:
        same_identity = all(
            reference.get(field) == observed.get(field)
            for field in identity_fields
        )
        discriminates = (
            fixture['positive_observation']
            != fixture['negative_observation']
        )
    return {
        'same_identity': same_identity,
        'discriminates': discriminates,
        'admit_evidence': same_identity and discriminates,
    }
