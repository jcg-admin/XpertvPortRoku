"""Adjudica la campaña productora sin sumar casos repetidos ni otorgar cobertura."""

from collections import Counter

CAMPAIGN = "coord-execution-populations/bridge-wire-producer"
DESKTOP = "coord-execution-populations/desktop"
FIXTURES = "Bridge emits correlated wire fixtures"
MANIFEST = "doc/project-management/planning/quality/execution-populations.json"


def apply(sheets):
    """Exige correspondencia ordenada de aserciones incluso al intercalar la emisión."""
    rows = sheets["Test Cases"]["rows"]
    current = [r for r in rows if r[12] == DESKTOP and r[13] == "current"]
    older = [r for r in rows if r[12] == CAMPAIGN and r[13] == "overlap_not_additive"]
    fixture = [r for r in older if r[2] == FIXTURES]
    repeated = [r for r in older if r[2] != FIXTURES]
    if (len(older) != 79 or len(current) != 78 or len(fixture) != 1
            or len({r[2] for r in current}) != len(current)
            or [(r[2], r[3], r[7]) for r in repeated] != [(r[2], r[3], r[7]) for r in current]
            or Counter(r[11] for r in older) != {"not_adjudicated": 79}
            or fixture[0][3] != "PASS" or fixture[0][7] != current[0][7]):
        raise ValueError("Producer overlap identity or outcome differs")
    edges = sheets["Traceability Matrix"]["rows"]
    for replica, reference in zip(repeated, current, strict=True):
        replica[11], replica[17], replica[18] = (
            "nonadditive_case_match", "nonadditive_replay", reference[6])
        edges.append([replica[0], "REPLAYS_CASE", reference[0], "no_additional_coverage", MANIFEST])
    row, = fixture
    row[11], row[14], row[15], row[17], row[18] = (
        "obligation_only", "XPR-COORD-OBL-D02-R02", "XPR-PBI-ASIS-D02", "technical_responsibility", row[5])
    edges.append([row[0], "APPLIES_TO", row[14], "synthetic_fixture_emission", MANIFEST])
    return {"matched": len(repeated), "fixture_emissions": 1, "additional_current_executions": 0}
