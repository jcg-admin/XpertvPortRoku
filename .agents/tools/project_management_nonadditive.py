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


def bridge_replays(root, sheets):
    """Comprueba la misma etiqueta, oráculo y observación por suite y orden."""
    import json
    import project_management_reconciliation as audit

    roku = "coord-execution-populations/roku"
    wire = "coord-execution-populations/bridge-wire"
    sizes = {"bridge_transport": 35, "session_delivery": 64}
    rows = sheets["Test Cases"]["rows"]
    edges = sheets["Traceability Matrix"]["rows"]
    cached = {}

    def sample(row):
        path, loc = row[6].rsplit(":", 1)
        if path not in cached:
            cached[path] = (root / path).read_text(encoding="utf-8").splitlines()
        raw = cached[path][int(loc) - 1]
        verdict, record = raw.split(" ", 1)
        value = json.loads(record)
        if value["label"] != row[2] or verdict != row[3] or set(value) != {"actual", "expected", "label"}:
            raise ValueError(f"Wire observation lacks an exact oracle: {row[0]}")
        return verdict, value

    manifest = audit.read(root, MANIFEST)
    by_campaign = {r["campaign"]: {s["suite"]: s for s in r["suites"]}
                   for r in manifest["campaigns"]}
    adjudicated = 0
    established = 0
    for suite, count in sizes.items():
        current, nonadditive = [
            sorted((r for r in rows if r[12] == campaign and r[4] == suite and r[13] == population),
                   key=lambda r: int(r[6].rsplit(":", 1)[1]))
            for campaign, population in ((roku, "current"), (wire, "overlap_not_additive"))
        ]
        if len(current) != count or len(nonadditive) != count:
            raise ValueError(f"Wire replay population differs: {suite}")
        test_paths = {by_campaign[context][suite]["test_source"] for context in (roku, wire)}
        if len(test_paths) != 1:
            raise ValueError(f"Wire replay uses a different test source: {suite}")
        signature, = test_paths
        first, second = current[0][7], nonadditive[0][7]
        if (audit.git(root, "show", f"{first}:{signature}") !=
                audit.git(root, "show", f"{second}:{signature}")):
            raise ValueError(f"Wire replay source differs: {suite}")
        for latest, earlier in zip(current, nonadditive, strict=True):
            if sample(latest) != sample(earlier):
                raise ValueError(f"Wire replay oracle differs: {earlier[0]}")
            if earlier[11] == "not_adjudicated":
                earlier[11], earlier[17], earlier[18] = (
                    "nonadditive_case_match", "nonadditive_replay", latest[6])
                edges.append([earlier[0], "REPLAYS_CASE", latest[0], "same_oracle_no_coverage", MANIFEST])
                adjudicated += 1
            elif earlier[11] == "obligation_or_task_only":
                established += 1
            else:
                raise ValueError(f"Existing wire disposition changed: {earlier[0]}")
    if adjudicated != 94 or established != 5:
        raise ValueError("Wire replay changed a pre-existing technical responsibility")
    return {"matched": adjudicated, "existing_responsibility_preserved": established,
            "additional_current_executions": 0}
