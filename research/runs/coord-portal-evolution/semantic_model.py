"""Modelo candidato abstracto; no es un protocolo ni una implementación Roku."""
import json
from dataclasses import dataclass, replace
from pathlib import Path

HERE = Path(__file__).resolve().parent


@dataclass(frozen=True)
class Context:
    revision: str
    owner: str
    operation: str


@dataclass(frozen=True)
class Observation:
    context: Context
    occurrence: str
    transport: bool
    semantic: bool
    coherent: bool


def classify(current, observed, recorded):
    if not observed.transport:
        return 'transport_failed'
    if not observed.semantic:
        return 'semantic_failed'
    if not observed.coherent:
        return 'incoherent'
    if observed.context != current:
        return 'retired_context'
    # Solo en este modelo la identidad de ocurrencia está disponible.
    # No se atribuye esa identidad a los campos existentes de producción.
    if observed.occurrence in recorded:
        return 'repeat_requires_policy'
    return 'eligible_for_effect_decision'


@dataclass(frozen=True)
class Revision:
    version: int
    identity: str


def commit_model(current, expected, proposed, *, verified, staged, confirm):
    """Transición lógica hipotética con comparación de revisión cooperativa."""
    if current != expected or not verified or not staged or not confirm:
        return current
    if proposed.version <= current.version:
        return current
    return proposed


def run():
    context = Context('revision-a', 'owner-a', 'operation-a')
    obs = Observation(context, 'occurrence-a', True, True, True)
    old = Revision(12, 'synthetic-a')
    newer = Revision(13, 'synthetic-b')
    tests = [
        ('M01', classify(context, obs, set()), 'eligible_for_effect_decision'),
        ('M02', classify(context, replace(obs, transport=False), set()), 'transport_failed'),
        ('M03', classify(context, replace(obs, semantic=False), set()), 'semantic_failed'),
        ('M04', classify(context, replace(obs, coherent=False), set()), 'incoherent'),
        ('M05', classify(replace(context, revision='revision-b'), obs, set()), 'retired_context'),
        ('M06', classify(replace(context, owner='owner-b'), obs, set()), 'retired_context'),
        ('M07', classify(replace(context, operation='operation-b'), obs, set()), 'retired_context'),
        ('M08', classify(context, obs, {'occurrence-a'}), 'repeat_requires_policy'),
        ('M09', classify(context, replace(obs, occurrence='occurrence-b'), {'occurrence-a'}), 'eligible_for_effect_decision'),
        ('M10', commit_model(old, old, newer, verified=True, staged=True, confirm=True).identity, 'synthetic-b'),
        ('M11', commit_model(old, old, Revision(11, 'older'), verified=True, staged=True, confirm=True).identity, 'synthetic-a'),
        ('M12', commit_model(old, old, Revision(12, 'same-version-other'), verified=True, staged=True, confirm=True).identity, 'synthetic-a'),
        ('M13', commit_model(old, old, newer, verified=True, staged=False, confirm=True).identity, 'synthetic-a'),
        ('M14', commit_model(old, old, newer, verified=False, staged=True, confirm=True).identity, 'synthetic-a'),
        ('M15', commit_model(newer, old, Revision(14, 'later'), verified=True, staged=True, confirm=True).identity, 'synthetic-b'),
        ('M16', commit_model(old, old, newer, verified=True, staged=True, confirm=False).identity, 'synthetic-a'),
    ]
    expected = json.loads((HERE/'model-expected.json').read_text())
    assert [(i,e) for i,_,e in tests] == [(r['id'],r['expected']) for r in expected]
    cases = [dict(id=i, observed=o, expected=e, passed=o==e) for i,o,e in tests]
    assert all(x['passed'] for x in cases)
    result = dict(cases=cases, passed=len(cases), status='abstract_candidate_only',
                  limits='No native occurrence identifier, real authority, filesystem atomicity, or approved OTA policy. Eligibility is not delivery or permission.')
    (HERE/'model-results.json').write_text(json.dumps(result, indent=2)+'\n')
    print(f'{len(cases)}/{len(cases)} contratos del modelo abstracto')


if __name__ == '__main__':
    run()
