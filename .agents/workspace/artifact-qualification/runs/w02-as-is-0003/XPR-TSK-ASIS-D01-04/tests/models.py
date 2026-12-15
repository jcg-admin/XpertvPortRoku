"""Modelo diagnóstico aislado; sin efectos externos."""

def identity(case, red):
    """Contrastar identidad compuesta y capacidad de distinguir resultados."""
    identity_fields = ('artifact_sha256', 'component', 'token', 'signature', 'cil_sha256')
    reference, observed = case['reference'], case['observed']
    same = (reference['token'] == observed['token'] if red else
            all(reference.get(k) == observed.get(k) for k in identity_fields))
    discriminates = (True if red else
                     case['positive_observation'] != case['negative_observation'])
    return {'same_identity': same, 'discriminates': discriminates,
            'admit_evidence': same and discriminates}
