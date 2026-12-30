"""Reejecuta cohortes de rediseño revisadas, sin construir ni instalar."""
from io import BytesIO
import json
from pathlib import Path
import re
import tarfile

from lab0010_qualification import digest, require, run, write

PRIMARY_RED = "080a98a014630ab3cc87fff81982b59bbf11d7de"
QUALITY_RED = "c327dc37789a06968d21aea3ac806a03040e434b"
RESUME_RED = "116aeceb0ba3be6e630cf4616e12be79c88594d9"
RAIL_RED = "20298550aa7e65fc36ab32b097d3fe6201be40d7"
FAVORITE_RAIL_RED = "a67c033713a87d1dbd48291283df880d6ef270e0"
CASES_PATH = Path(__file__).with_name("lab0013-cases.json")
NODE = "build/roku-only/node/"
# La lista ejecutable no se obtiene de los resultados ni del manifiesto.
COHORTS = (
    ("run_subtitle_lifecycle", "seek-clock-red", PRIMARY_RED),
    ("run_subtitle_lifecycle", "seek-clock-green", None),
    ("run_initial_native_priority", "quality-red", QUALITY_RED),
    ("run_initial_native_priority", "quality-green", None),
    ("run_vod_resume_choice", "red", RESUME_RED),
    ("run_vod_resume_choice", "green", None),
    ("run_settings_vod_resume", "green", None),
    ("run_settings_vod_quality", "green", None),
    ("run_composite_vod_journey", "green", None),
    ("run_parental_pin_lock", "green", None),
    ("run_vod_episode_navigation", "green", None),
    ("run_native_audio_request", "ownership-green", None),
    ("run_home_continue_watching", "green", None),
    ("run_home_continue_watching", "remove-progress", None),
    ("run_catalog_rail_compact", "red", RAIL_RED),
    ("run_catalog_rail_compact", "green", None),
    ("run_catalog_rail_compact", "shelf-red", FAVORITE_RAIL_RED),
    ("run_catalog_rail_compact", "shelf-green", None),
    ("run_search_navigation_restore", "inflight", None),
)

def case_key(runner, phase):
    return f"{runner}:{phase}"


def reviewed_cases(data):
    """El manifiesto revisado debe enumerar todas las cohortes, no comandos."""
    require(isinstance(data, dict) and set(data) == {
        case_key(runner, phase) for runner, phase, _ in COHORTS
    }, "Unexpected redesign qualification cohort set")
    for runner, phase, red in COHORTS:
        record = data[case_key(runner, phase)]
        require(isinstance(record, dict) and record.keys() == {"rows", "summaries"},
                "Invalid redesign case manifest")
        rows, summaries = record["rows"], record["summaries"]
        require(isinstance(rows, list) and bool(rows) and all(
            isinstance(row, list) and len(row) == 2 and row[0] in {"PASS", "FAIL"}
            and isinstance(row[1], str) and bool(row[1]) for row in rows
        ), "Missing exact redesign case identities")
        failures = sum(row[0] == "FAIL" for row in rows)
        require((failures > 0) == bool(red) and isinstance(summaries, list)
                and all(type(count) is int and count >= 0 for count in summaries)
                and sum(summaries) == failures,
                "Invalid redesign RED/GREEN manifest")
    return data


def observation_rows(raw):
    """Lee el identificador final, incluso en dobles con valores JSON anidados."""
    rows = []
    for line in raw.splitlines():
        if not line.startswith((b"PASS {", b"FAIL {")):
            continue
        status, _, payload = line.partition(b" ")
        # check_value histórico envuelve cadenas JSON sin escapar su contenido.
        # El campo final label sí se serializa como cadena simple.
        label = re.search(rb'(?:\{|,)"label":("(?:[^"\\]|\\.)*")\}$', payload)
        require(label is not None, "Missing exact redesign case label")
        rows.append([status.decode(), json.loads(label[1])])
    return rows


def validate_observations(raw, expected):
    """Coteja todos los resultados en orden, también los fallos previstos."""
    observed = observation_rows(raw)
    summaries = [int(count) for count in re.findall(rb"^FAILURES= *(\d+) *$", raw, flags=re.M)]
    require(observed == expected["rows"] and summaries == expected["summaries"],
            "Unexpected redesign qualification assertions")


def materialize_archive(directory, revision, paths, env):
    """Recupera exclusivamente los bytes Git exactos en una nueva custodia."""
    archive = run("git", "--no-replace-objects", "-c", "protocol.allow=never",
                  "archive", "--format=tar", revision, *paths, env=env)
    hashes = {}
    with tarfile.open(fileobj=BytesIO(archive), mode="r:") as stream:
        for member in stream:
            path = Path(member.name)
            require(not path.is_absolute() and ".." not in path.parts and
                    (member.isfile() or member.isdir()), "Unexpected Git archive member")
            if member.isdir():
                continue
            require(member.name not in hashes, "Duplicate Git archive member")
            with stream.extractfile(member) as body:
                write(directory, member.name, body.read())
            hashes[member.name] = digest(directory / member.name)
    require(bool(hashes), "Empty qualification source archive")
    return hashes


def integral_redesign(profile, scripts, good, red, node, brs, env):
    """Materializa una sola copia de las pruebas y cada árbol de fuentes."""
    require(profile.red_revision == PRIMARY_RED, "Unexpected primary LAB-0013 RED")
    expected = reviewed_cases(json.loads(CASES_PATH.read_bytes()))
    recipe_inputs = materialize_archive(scripts, profile.source_revision, (
        NODE, "tests/roku", ".agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs",
    ), env)
    source_hashes = {}
    for revision in {profile.source_revision, *(value for _, _, value in COHORTS if value)}:
        if revision != profile.source_revision:
            run("git", "--no-replace-objects", "-c", "protocol.allow=never",
                "merge-base", "--is-ancestor", revision, profile.source_revision, env=env)
        directory = good if revision == profile.source_revision else red / revision
        source_hashes[revision] = materialize_archive(directory, revision + ":xupertv-lib/src", (), env)
    results = []
    for runner, phase, revision in COHORTS:
        directory = red / revision if revision else good
        outcome = run(node, scripts / (NODE + runner + ".mjs"), directory, brs, phase, env=env)
        cases = expected[case_key(runner, phase)]
        validate_observations(outcome, cases)
        rows = cases["rows"]
        results.append(dict(runner=NODE + runner + ".mjs", phase=phase,
                            revision=revision or profile.source_revision, log=outcome.decode(),
                            pass_count=sum(row[0] == "PASS" for row in rows),
                            fail_count=sum(row[0] == "FAIL" for row in rows)))
    return dict(red_revision=PRIMARY_RED,
                red_fail=sum(row["fail_count"] for row in results),
                green_pass=sum(row["pass_count"] for row in results if not row["phase"].endswith("red")),
                logs=results, scope="Owned local product behavior; physical NOT_RUN",
                recipe_inputs_sha256=recipe_inputs, source_inputs_sha256=source_hashes)
