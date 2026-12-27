"""Proyecta rutas de ejecución sin recatalogar evidencia histórica."""

from pathlib import Path
import json
import re

import project_management_reconciliation as audit
from project_management_source_paths import HISTORICAL_APP, app_relative, current_path, revision_app

NAMING_BASELINE = "69a48df9a95c779652c1e588a9632bfeff833018"
NAMING_RECEIPT = ".agents/workspace/product-characterization/runs/coord-roku-naming-contract/receipt.json"

MOVES = "build/roku-only/semantic/runtime_source_moves.json"
INVENTORY = "build/roku-only/semantic/opaque_source_inventory.json"
IDENTITY = (".agents/workspace/product-characterization/runs/"
            "coord-roku-product-identity/profile.json")
IDENTITY_RECEIPT_REVISION = "ecaecfa9324e8eb60f8301800b3816a97fea36a4"


def unique_object(pairs):
    record = dict(pairs)
    if len(record) != len(pairs):
        raise ValueError("Duplicate runtime source move")
    return record


def routes(root, prior=()):
    """Exige el mapa completo cuando existe; si no, sólo los cuatro previos."""
    previous = {app_relative(old): app_relative(new) for new, old, _, _ in prior}
    indexed = audit.read(root, INVENTORY)
    selected = previous
    if (root / MOVES).is_file():
        selected = json.loads((root / MOVES).read_bytes(), object_pairs_hook=unique_object)
        expected = {app_relative(row["old_path"]): app_relative(row["proposed_path"])
                    for row in indexed["entries"]}
        if len(expected) != 19 or selected != expected or len(set(selected.values())) != len(selected):
            raise ValueError("Runtime source moves do not match the 19 inventoried paths")
    consumers = {}
    for row in indexed["entries"]:
        old = app_relative(row["old_path"])
        if old not in selected:
            continue
        if current_path(root, row["old_path"]).exists():
            raise ValueError(f"Old and new runtime locators cannot coexist: {old}")
        for xml in row["xml_imports"]:
            consumers.setdefault(app_relative(xml), {})[selected[old]] = old
    return selected, consumers


def normalize_imports(raw, moves):
    """Reconstituye URI históricos completos, no subcadenas ni cambios XML."""
    for new, old in moves.items():
        def pattern(path):
            return rb"""(?P<quote>['"])pkg:/""" + re.escape(path.encode()) + rb"(?P=quote)"
        if re.search(pattern(old), raw):
            raise ValueError(f"Retired XML runtime import: {old}")
        raw, count = re.subn(pattern(new), lambda m: m["quote"] + b"pkg:/" + old.encode() + m["quote"], raw)
        if count != 1:
            raise ValueError(f"Expected one current XML script import: {new}")
    return raw


def sources(root, moves, consumers, historical, *, revision=None):
    """Lee el archivo reubicado y reconstituye las referencias declaradas."""
    relative = app_relative(historical)
    locator = f"{HISTORICAL_APP}/{moves.get(relative, relative)}"
    if revision is None:
        raw = current_path(root, locator).read_bytes()
    else:
        location = f"{revision_app(root, revision)}/{app_relative(locator)}"
        raw = audit.git(root, "show", f"{revision}:{location}")
    return normalize_imports(raw, consumers.get(relative, {}))


def visual_identity(root):
    """Sólo admite los pares visuales del recibo histórico fijado."""
    raw = (root / IDENTITY).read_bytes()
    if raw != audit.git(root, "show", f"{IDENTITY_RECEIPT_REVISION}:{IDENTITY}"):
        raise ValueError("Visual identity receipt differs from the pinned authority")
    return json.loads(raw)["checkout"]["identity_sources"]


MOVE_REVISION = "fe49da2b4548585c6268ec88b155fea9f5ed0db5"
ACTIVE_APP = "xupertv-roku/"


def verified_new_routes(root, prior):
    """Verifica el segundo corte por preimagen Git, sin inferencia funcional."""
    if not (root / MOVES).is_file():
        return {}
    moves, consumers = routes(root, prior)
    legacy_new = {app_relative(new) for new, _, _, _ in prior}
    current = {old: new for old, new in moves.items() if new not in legacy_new}
    if len(current) != 15:
        raise ValueError("Expected 15 new routes beyond the four historical moves")
    audit.git(root, "merge-base", "--is-ancestor", MOVE_REVISION, "HEAD")
    parent = MOVE_REVISION + "^"
    for old, new in current.items():
        before = audit.git(root, "show", f"{parent}:{ACTIVE_APP}{old}")
        after = audit.git(root, "show", f"{MOVE_REVISION}:{ACTIVE_APP}{new}")
        if before != after or audit.git(root, "ls-tree", "-r", "--name-only", MOVE_REVISION,
                                       "--", ACTIVE_APP + old):
            raise ValueError(f"New route does not preserve source bytes: {old}")
    moved_destinations = set(current.values())
    for xml, all_moves in consumers.items():
        selected = {new: old for new, old in all_moves.items() if new in moved_destinations}
        if selected:
            before = audit.git(root, "show", f"{parent}:{ACTIVE_APP}{xml}")
            after = audit.git(root, "show", f"{MOVE_REVISION}:{ACTIVE_APP}{xml}")
            if before != normalize_imports(after, selected):
                raise ValueError(f"New route commit changes XML beyond imports: {xml}")
    return current


STRICT_TDD_RECEIPT = ".agents/workspace/product-characterization/runs/coord-roku-strict-tdd/receipt.json"
VALUE_SPRINT_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-value-sprint/receipt.json"
GRID_CODEC_TIMER_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-grid-codec-timer/receipt.json"
DETAIL_CODEC_OWNER_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-detail-codec-owner/receipt.json"
GRID_PROBE_DONE_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-grid-probe-done/receipt.json"
GRID_PROBE_RESULT_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-grid-probe-result/receipt.json"
ACTIVE_PROXY_HANDOFF_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-active-proxy-handoff/receipt.json"
DISPLAY_MODE_OWNER_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-display-mode-owner/receipt.json"
LIVE_STATUS_NOTICE_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-live-status-notice/receipt.json"
SUBTITLE_DELAY_START_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-subtitle-delay-start/receipt.json"
OWNED_INDEPENDENCE_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-owned-profile/receipt.json"
OWN_SPRINT_ROKU_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-own-sprint-roku/receipt.json"
NEXT_BOUNDARIES_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-next-boundaries/receipt.json"
CURRENT_SCOPE_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-current-scope/receipt.json"
BOUNDED_COMPLETION_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-bounded-completion/receipt.json"
PARALLEL_C06_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-parallel-c06/receipt.json"
PUBLICATION_CONTINUITY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-publication-continuity/receipt.json"
REFERENCE_CUSTODY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-reference-custody/receipt.json"
INTEGRAL_BACKLOG_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-integral-backlog/receipt.json"
SELECTION_BOUNDARIES_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-selection-boundaries/receipt.json"
MODULAR_PLAYBACK_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-modular-playback/receipt.json"
SEARCH_OVERLAY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-search-payload/receipt.json"
VOD_CAPABILITY_PRESENTATION_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-vod-capability-and-presentation/receipt.json"
ATTEMPTS_AND_MEDIA_PATH_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-attempts-and-media-path/receipt.json"
RESPONSIBILITY_SPLIT_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-responsibility-split/receipt.json"
P0_PLAYBACK_PORTAL_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-p0-portal-directplay/receipt.json"
PLAYBACK_BOUNDARIES_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-playback-boundaries/receipt.json"
PLAYER_COMPOSITION_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-player-composition/receipt.json"
SEMANTIC_WAVE_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-semantic-wave/receipt.json"
CATALOG_CONTEXT_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-catalog-context/receipt.json"
MENUS_RECOVERY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-menus-recovery/receipt.json"
PARALLEL_CONTINUITY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-parallel-continuity/receipt.json"
PAUSE_CONTINUITY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-pause-notice-successor/receipt.json"
LOCAL_CONTINUITY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-local-continuation/receipt.json"
DIRECT_PLAY_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-direct-play/receipt.json"
SEARCH_NATIVE_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-search-and-native/receipt.json"
CATALOG_PLAYBACK_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-roku-catalog-playback/receipt.json"
PORTAL_ROUTING_RECEIPT = ".agents/workspace/connection-lifecycle/runs/coord-portal-routing/receipt.json"
UI_RECEIPT = ".agents/workspace/product-characterization/runs/coord-roku-scenegraph-ui/receipt.json"


def check_receipt_evidence(root, locator, receipt):
    """Impide rutas fuera del expediente y coteja los bytes recibidos."""
    evidence_root = (root / locator).parent
    if not receipt["evidence"]:
        raise ValueError("Missing source profile evidence")
    for name, digest in receipt["evidence"].items():
        relative = Path(name)
        evidence = evidence_root / relative
        if (relative.is_absolute() or ".." in relative.parts
                or not evidence.resolve().is_relative_to(evidence_root.resolve())
                or audit.digest(evidence.read_bytes()) != digest):
            raise ValueError(f"Source profile evidence differs: {name}")


def verified_source_revision(root):
    """Acepta sólo una línea de revisiones verificadas que concilie el árbol activo."""
    if not (root / NAMING_RECEIPT).is_file():
        return None
    revision = NAMING_BASELINE
    for locator in (NAMING_RECEIPT, UI_RECEIPT, STRICT_TDD_RECEIPT,
                    PORTAL_ROUTING_RECEIPT, CATALOG_PLAYBACK_RECEIPT, SEARCH_NATIVE_RECEIPT,
                    DIRECT_PLAY_RECEIPT, LOCAL_CONTINUITY_RECEIPT, PAUSE_CONTINUITY_RECEIPT,
                    PARALLEL_CONTINUITY_RECEIPT, MENUS_RECOVERY_RECEIPT, CATALOG_CONTEXT_RECEIPT,
                    SEMANTIC_WAVE_RECEIPT, PLAYER_COMPOSITION_RECEIPT, PLAYBACK_BOUNDARIES_RECEIPT, P0_PLAYBACK_PORTAL_RECEIPT,
                    RESPONSIBILITY_SPLIT_RECEIPT, ATTEMPTS_AND_MEDIA_PATH_RECEIPT,
                    VOD_CAPABILITY_PRESENTATION_RECEIPT, SEARCH_OVERLAY_RECEIPT, MODULAR_PLAYBACK_RECEIPT, SELECTION_BOUNDARIES_RECEIPT, INTEGRAL_BACKLOG_RECEIPT, REFERENCE_CUSTODY_RECEIPT, PUBLICATION_CONTINUITY_RECEIPT, PARALLEL_C06_RECEIPT, BOUNDED_COMPLETION_RECEIPT, CURRENT_SCOPE_RECEIPT, NEXT_BOUNDARIES_RECEIPT, OWN_SPRINT_ROKU_RECEIPT, OWNED_INDEPENDENCE_RECEIPT, VALUE_SPRINT_RECEIPT, GRID_CODEC_TIMER_RECEIPT, DETAIL_CODEC_OWNER_RECEIPT, GRID_PROBE_DONE_RECEIPT, GRID_PROBE_RESULT_RECEIPT, ACTIVE_PROXY_HANDOFF_RECEIPT, DISPLAY_MODE_OWNER_RECEIPT, LIVE_STATUS_NOTICE_RECEIPT, SUBTITLE_DELAY_START_RECEIPT):
        if not (root / locator).is_file():
            continue
        receipt = audit.read(root, locator)
        current = receipt["source_revision"]
        audit.git(root, "merge-base", "--is-ancestor", revision, current)
        audit.git(root, "merge-base", "--is-ancestor", current, "HEAD")
        check_receipt_evidence(root, locator, receipt)
        if locator in (STRICT_TDD_RECEIPT, PORTAL_ROUTING_RECEIPT, CATALOG_PLAYBACK_RECEIPT, SEARCH_NATIVE_RECEIPT,
                    DIRECT_PLAY_RECEIPT, LOCAL_CONTINUITY_RECEIPT, PAUSE_CONTINUITY_RECEIPT,
                    PARALLEL_CONTINUITY_RECEIPT, MENUS_RECOVERY_RECEIPT, CATALOG_CONTEXT_RECEIPT,
                    SEMANTIC_WAVE_RECEIPT, PLAYER_COMPOSITION_RECEIPT, PLAYBACK_BOUNDARIES_RECEIPT, P0_PLAYBACK_PORTAL_RECEIPT,
                    ATTEMPTS_AND_MEDIA_PATH_RECEIPT, VOD_CAPABILITY_PRESENTATION_RECEIPT, SEARCH_OVERLAY_RECEIPT, MODULAR_PLAYBACK_RECEIPT, SELECTION_BOUNDARIES_RECEIPT, INTEGRAL_BACKLOG_RECEIPT, REFERENCE_CUSTODY_RECEIPT, PARALLEL_C06_RECEIPT, BOUNDED_COMPLETION_RECEIPT, CURRENT_SCOPE_RECEIPT, NEXT_BOUNDARIES_RECEIPT, OWN_SPRINT_ROKU_RECEIPT, OWNED_INDEPENDENCE_RECEIPT, VALUE_SPRINT_RECEIPT, GRID_CODEC_TIMER_RECEIPT, DETAIL_CODEC_OWNER_RECEIPT, GRID_PROBE_DONE_RECEIPT, GRID_PROBE_RESULT_RECEIPT, ACTIVE_PROXY_HANDOFF_RECEIPT, DISPLAY_MODE_OWNER_RECEIPT, LIVE_STATUS_NOTICE_RECEIPT, SUBTITLE_DELAY_START_RECEIPT):
            check_strict_tdd(root, receipt, revision, locator)
        if locator == DIRECT_PLAY_RECEIPT:
            check_direct_play_outcomes(root, receipt)
        if locator == LOCAL_CONTINUITY_RECEIPT:
            check_local_continuity(root, receipt)
        if locator == PAUSE_CONTINUITY_RECEIPT:
            check_pause_continuity(root, receipt)
        if locator in (PARALLEL_CONTINUITY_RECEIPT, MENUS_RECOVERY_RECEIPT):
            check_parallel_continuity(root, receipt)
        if locator == CATALOG_CONTEXT_RECEIPT:
            check_catalog_context(root, receipt)
        if locator == SEMANTIC_WAVE_RECEIPT:
            check_parallel_continuity(root, receipt)
            check_semantic_characterizations(root, receipt)
        if locator == PLAYER_COMPOSITION_RECEIPT:
            check_player_composition(root, receipt)
        if locator == PLAYBACK_BOUNDARIES_RECEIPT:
            check_parallel_continuity(root, receipt)
            check_semantic_characterizations(root, receipt, {"manifest_proxy_endpoint": 6})
        if locator == P0_PLAYBACK_PORTAL_RECEIPT:
            check_parallel_continuity(root, receipt)
            check_semantic_characterizations(root, receipt, {"vod_season_grouping": 10})
            covered = {path for spec in receipt["scopes"] for path in spec["green_product_paths"]}
            covered.update(path for spec in receipt["characterizations"] for path in spec["product_paths"])
            if covered != set(receipt["changed_paths"]):
                raise ValueError("P0 product changes lack directed evidence")
        if locator == RESPONSIBILITY_SPLIT_RECEIPT:
            check_characterized_split(root, receipt, revision)
        if locator == ATTEMPTS_AND_MEDIA_PATH_RECEIPT:
            check_attempts_and_media_path(root, receipt)
        if locator == VOD_CAPABILITY_PRESENTATION_RECEIPT:
            check_mixed_characterization(root, receipt, {
                "settings_codec_guidance": 8, "portal_candidate_input": 6, "category_rail_layout": 9,
            })
        if locator == SEARCH_OVERLAY_RECEIPT:
            check_mixed_characterization(root, receipt, {"portal_attempt_lifecycle": 6})
        if locator == MODULAR_PLAYBACK_RECEIPT:
            check_mixed_characterization(root, receipt, {})
        if locator == SELECTION_BOUNDARIES_RECEIPT:
            check_mixed_characterization(root, receipt, {
                "live_guide_width": 9, "vod_fallback_selection": 6, "declared_media_consumers": 32
            })
            check_selection_loopback(root, locator)
        if locator == INTEGRAL_BACKLOG_RECEIPT:
            check_mixed_characterization(root, receipt, {"ts_audio_language_policy": 19})
        if locator == REFERENCE_CUSTODY_RECEIPT:
            check_mixed_characterization(root, receipt, {"manifest_window_layout": 19})
            check_reference_custody(root, locator)
        if locator == PUBLICATION_CONTINUITY_RECEIPT:
            check_local_source_profile(root, receipt, revision, locator)
            if receipt["scopes"]:
                raise ValueError("Characterization-only receipt cannot claim a functional correction")
            check_mixed_characterization(root, receipt, {
                "vod_audio_preference": 6, "settings_connection_presentation": 7,
            })
        if locator == PARALLEL_C06_RECEIPT:
            check_mixed_characterization(root, receipt, {
                "vod_route_context": 5, "catalog_viewport": 9, "portal_reachable_integer_contract": 6,
            })
        if locator == BOUNDED_COMPLETION_RECEIPT:
            abort_path = check_codec_cache_read_abort(root, receipt)
            check_mixed_characterization(root, receipt, {"vod_grid_direction": 9}, {abort_path})
        if locator == CURRENT_SCOPE_RECEIPT:
            check_mixed_characterization(root, receipt, {"settings_option_navigation": 8})
            check_local_fmp4_truncation(root, locator)
        if locator == NEXT_BOUNDARIES_RECEIPT:
            check_mixed_characterization(root, receipt, {"debug_header_presentation": 11})
        if locator == OWN_SPRINT_ROKU_RECEIPT:
            check_mixed_characterization(root, receipt, {})
        if locator == OWNED_INDEPENDENCE_RECEIPT:
            paths = check_owned_independence(root, receipt, locator)
            check_mixed_characterization(root, receipt, {}, paths)
        if locator in (VALUE_SPRINT_RECEIPT, GRID_CODEC_TIMER_RECEIPT, DETAIL_CODEC_OWNER_RECEIPT, GRID_PROBE_DONE_RECEIPT, GRID_PROBE_RESULT_RECEIPT, ACTIVE_PROXY_HANDOFF_RECEIPT, DISPLAY_MODE_OWNER_RECEIPT, LIVE_STATUS_NOTICE_RECEIPT, SUBTITLE_DELAY_START_RECEIPT):
            check_mixed_characterization(root, receipt, {})
        revision = current
    tree = revision_app(root, revision)
    inventory = audit.git(root, "ls-tree", "-r", "--name-only", "-z", revision, "--", tree)
    expected = {item for item in inventory.decode().split("\0") if item}
    actual = {p.relative_to(root).as_posix() for p in (root / tree).rglob("*") if p.is_file()}
    if expected != actual or any((root / name).read_bytes() != audit.git(root, "show", f"{revision}:{name}")
                                 for name in expected):
        raise ValueError("Current product source differs from the verified source receipts")
    return revision


def naming_baseline(root):
    """Distingue la evidencia histórica del árbol actual verificado."""
    return NAMING_BASELINE if verified_source_revision(root) else None


def tdd_observations(root, locator, allow_repeated_labels=False, legacy_envelope_output=False):
    """Cuenta casos etiquetados, sin confundir salida cero con aprobación."""
    path = Path(locator)
    if path.is_absolute() or ".." in path.parts:
        raise ValueError("Unscoped TDD log")
    rows = []
    for line in (root / path).read_text().splitlines():
        if line.startswith(("PASS {", "FAIL {")):
            verdict, data = line.split(" ", 1)
            try:
                label = json.loads(data)["label"]
            except json.JSONDecodeError:
                # brs 0.45 no escapa el JSON anidado en los dos oráculos históricos.
                match = re.search(r',"label":"([a-zA-Z0-9 _-]+)"}$', data) if legacy_envelope_output else None
                if match is None:
                    raise
                label = match[1]
            rows.append((verdict, label))
    if not rows or (not allow_repeated_labels and len({label for _, label in rows}) != len(rows)):
        raise ValueError("Incomplete or duplicate TDD observations")
    return rows


def check_local_source_profile(root, receipt, previous, locator):
    """Verifica el delta exacto y el perímetro de una ejecución local."""
    if (receipt["base_source_revision"] != previous or receipt["physical"] != "NOT_RUN"
            or receipt["package_generated"] is not False):
        raise ValueError("TDD receipt does not extend the verified local source")
    folder = (root / locator).parent
    compile_receipt = json.loads((folder / "compile.json").read_text())
    guard = json.loads((folder / "python-guard.json").read_text())
    regression = (folder / "runtime-current.log").read_text().splitlines()
    if (compile_receipt["compile"] != "PASS" or compile_receipt["package_generated"] is not False
            or compile_receipt["physical"] != "NOT_RUN" or len(regression) != 362
            or not all(line.startswith("PASS ") and line[5:].strip() for line in regression)
            or guard["python_count"] != receipt["remaining_python"] or guard["unexpected"] or guard["stale"]):
        raise ValueError("Strict TDD campaign evidence does not reconcile")
    source = receipt["source_revision"]
    published = receipt.get("base_commit", receipt.get("published_base"))
    audit.git(root, "merge-base", "--is-ancestor", previous, published)
    audit.git(root, "merge-base", "--is-ancestor", published, source)
    tree = revision_app(root, source)
    if audit.git(root, "diff", "--name-only", previous, published, "--", tree):
        raise ValueError("Bundle baseline differs from the previous verified source")

    raw = audit.git(root, "diff", "--name-only", "--no-renames", "-z", published, source, "--", tree)
    changed = sorted(filter(None, raw.decode().split(chr(0))))
    if not changed or changed != receipt["changed_paths"]:
        raise ValueError("TDD product delta differs from its declared scope")
    return published, source, tree


def check_strict_tdd(root, receipt, previous, locator=STRICT_TDD_RECEIPT):
    """Vincula fases cronológicas y el delta productivo exacto."""
    published, source, tree = check_local_source_profile(root, receipt, previous, locator)
    scopes = audit.index_unique(receipt["scopes"], "scope")
    if not scopes:
        raise ValueError("TDD receipt contains no verified behavior")
    for spec in scopes.values():
        red, green = spec["red"], spec["green"]
        for parent, child in ((published, red["revision"]), (red["revision"], green["revision"]),
                              (green["revision"], source)):
            audit.git(root, "merge-base", "--is-ancestor", parent, child)
        if (red["revision"] == green["revision"]
                or audit.git(root, "diff", "--name-only", red["revision"] + "^", red["revision"], "--", tree)):
            raise ValueError("RED must precede product changes")
        red_bytes = audit.git(root, "show", f"{red['revision']}:{red['path']}")
        if red_bytes != (root / red["path"]).read_bytes():
            raise ValueError("RED log differs from the original test commit")
        touched = audit.git(root, "diff", "--name-only", green["revision"] + "^",
                            green["revision"], "--", tree).decode().splitlines()
        if sorted(touched) != spec["green_product_paths"]:
            raise ValueError("GREEN commit does not match the declared source")
        observations = []
        for phase in (red, green):
            rows = tdd_observations(root, phase["path"],
                                    allow_repeated_labels=spec["scope"] == "cache_favorites_owner",
                                    legacy_envelope_output=spec["scope"] in
                                    ("portal_provider_outcomes", "portal_retry_allowlist"))
            if audit.digest((root / phase["path"]).read_bytes()) != phase["sha256"]:
                raise ValueError("Changed strict TDD log")
            if (sum(verdict == "PASS" for verdict, _ in rows) != phase["pass"]
                    or sum(verdict == "FAIL" for verdict, _ in rows) != phase["fail"]):
                raise ValueError("TDD outcome count differs")
            observations.append([label for _, label in rows])
        if red["fail"] < 1 or green["fail"] != 0 or observations[0] != observations[1]:
            raise ValueError("TDD phases must exercise the same behavior")

def check_direct_play_outcomes(root, receipt):
    """Justifica los ámbitos separados y registra abortos como tales."""
    folder = (root / DIRECT_PLAY_RECEIPT).parent.relative_to(root)
    loopback = audit.read(root, str(folder / "media-loopback.json"))
    expected = {
        "progressive_mp4": "mp4", "progressive_mpegts": "ts",
        "hls_mpegts": "hls", "hls_fmp4": "hls",
    }
    cases = loopback["cases"]
    if (len(cases) != len(expected) or {c["transport"]: c["format"] for c in cases} != expected
            or any(c["decode"] != "PASS" for c in cases)
            or not any(row["status"] == 404 for row in loopback["requests"])
            or loopback["physical"] != "NOT_RUN" or loopback["native_video_node"] != "NOT_RUN"):
        raise ValueError("Local DirectPlay transport campaign differs from its scope")
    spec = receipt["vod_unknown"]
    red, green = spec["red"], spec["green"]
    for prior, later in ((receipt["base_commit"], red), (red, green), (green, receipt["source_revision"])):
        audit.git(root, "merge-base", "--is-ancestor", prior, later)
    product = revision_app(root, receipt["source_revision"])
    if (audit.git(root, "diff", "--name-only", red + "^", red, "--", product)
            or audit.git(root, "diff", "--name-only", green + "^", green, "--", product).decode().splitlines()
            != [f"{product}/components/VideoPlayer.brs"]):
        raise ValueError("VOD runtime abort evidence does not precede its product fix")
    red_log = (root / spec["red_path"]).read_bytes()
    green_log = (root / spec["green_path"]).read_bytes()
    if (red_log != audit.git(root, "show", f"{red}:{spec['red_path']}")
            or green_log != audit.git(root, "show", f"{green}:{spec['green_path']}")
            or red_log.decode().splitlines() != [
                "RED start unknown: Invalid cannot be negated (interpreter exit 0)",
                "RED switch unknown: Invalid cannot be negated (interpreter exit 0)",
                "PASS start explicit: 3/3", "PASS switch explicit: 2/2", "PASS switch supported: 2/2",
            ]
            or green_log.decode().splitlines() != [
                "PASS start unknown: 3/3", "PASS switch unknown: 2/2",
                "PASS start explicit: 3/3", "PASS switch explicit: 2/2", "PASS switch supported: 2/2",
            ]):
        raise ValueError("Incorrect accounting of VOD runtime aborts")
    return cases

def check_local_continuity(root, receipt):
    """Valida el traslado del oráculo de sesión."""
    check_python_probe_relocations(root, receipt, LOCAL_CONTINUITY_RECEIPT,
                                   {"run_session_stale_probe.py": ("session-stale", 10, False)})


def check_pause_continuity(root, receipt):
    """Valida sólo las migraciones reproducidas del corte."""
    expected = {"run_renewal_ownership_probe.py": ("renewal", 10, False),
                "run_startup_isolated.py": ("startup", 8, True)}
    names = audit.index_unique(receipt["migrations"], "script")
    if {name: entry["log_stem"] for name, entry in names.items()} != {
            name: spec[0] for name, spec in expected.items()}:
        raise ValueError("Invalid migration scope")
    check_python_probe_relocations(root, receipt, PAUSE_CONTINUITY_RECEIPT, expected)


def check_python_probe_relocations(root, receipt, bundle_locator, migrations):
    """Concilia inventarios, revisiones y resultados antes y después de cada traslado."""
    route_list = "build/roku-only/node/legacy_python_snapshot.json"
    revision = receipt["source_revision"]
    prior = receipt["base_commit"]
    before = json.loads(audit.git(root, "show", f"{prior}:{route_list}"))["paths"]
    after = json.loads(audit.git(root, "show", f"{revision}:{route_list}"))["paths"]
    if (not set(migrations) <= set(before)
            or [path for path in before if path not in migrations] != after
            or len(after) != receipt["remaining_python"]):
        raise ValueError("Python migration scope does not reconcile")
    for name, (stem, count, startup) in migrations.items():
        old = f"tests/roku/{name}"
        new = f".agents/tools/roku/{name}"
        if not (root / new).is_file() or (root / old).exists():
            raise ValueError("Python migration scope does not reconcile")
        if not stem or any(char not in "abcdefghijklmnopqrstuvwxyz0123456789-" for char in stem):
            raise ValueError("Unscoped migration log")
        locator = Path(bundle_locator).with_name(stem + ".log")
        baseline_log = locator.with_name(stem + "-before.log")
        observed = (root / locator).read_bytes()
        if observed != (root / baseline_log).read_bytes():
            raise ValueError("The relocated probe changed its observations")
        if startup:
            output = observed.decode()
            cases = re.findall(r"(?m)^PASS  ([a-z-]+)$", output)
            fingerprints = re.findall(r"(?m)^SOURCE \w+ [0-9a-f]{64}$", output)
            if (len(cases) != count or len(set(cases)) != count or len(fingerprints) != 7
                    or re.search(r"(?m)^FAIL ", output)):
                raise ValueError("Incomplete replay of the startup probe")
        else:
            rows = tdd_observations(root, str(locator))
            if len(rows) != count or any(verdict != "PASS" for verdict, _ in rows):
                raise ValueError("Incomplete replay of the session probe")

def check_parallel_continuity(root, receipt):
    """No atribuye al siguiente corte un traslado todavía no integrado."""
    route_list = "build/roku-only/node/legacy_python_snapshot.json"
    before = audit.git(root, "show", f"{receipt['base_commit']}:{route_list}")
    after = audit.git(root, "show", f"{receipt['source_revision']}:{route_list}")
    if before != after or len(json.loads(after)["paths"]) != receipt["remaining_python"]:
        raise ValueError("Unexpected migration in parallel continuity")

def check_catalog_context(root, receipt):
    """Conserva las ejecuciones activas y las históricas como perfiles distintos."""
    route_list = "build/roku-only/node/legacy_python_snapshot.json"
    removed = {
        "live_watch/replay.py": "run_live_watch_replay.py",
        "catalog_timeout/replay.py": "run_catalog_timeout.py",
        "catalog_timeout/replay_parser.py": "run_catalog_timeout_parser.py",
        "catalog_timeout/replay_transport.py": "run_catalog_timeout_transport.py",
    }
    before = json.loads(audit.git(root, "show", f"{receipt['base_commit']}:{route_list}"))["paths"]
    after = json.loads(audit.git(root, "show", f"{receipt['source_revision']}:{route_list}"))["paths"]
    if (not set(removed).issubset(before) or after != [name for name in before if name not in removed]
            or len(after) != receipt["remaining_python"]):
        raise ValueError("Catalog context migration inventory differs")
    for old, new in removed.items():
        if (root / "tests/roku" / old).exists() or not (root / ".agents/tools/roku" / new).is_file():
            raise ValueError("Catalog context migration paths differ")
    folder = (root / CATALOG_CONTEXT_RECEIPT).parent
    expected = {
        "watch-archive-green": (6, 0), "watch-archive-red": (3, 3),
        "watch-active-green": (8, 0), "watch-active-red": (4, 4),
        "catalog-green": (31, 0), "catalog-red": (12, 9), "catalog-parser-green": (6, 0),
        "catalog-parser-red": (3, 3), "catalog-transport": (9, 0),
    }
    for name, (passes, fails) in expected.items():
        before_log = (folder / f"{name}.before.log").read_bytes()
        after_log = (folder / f"{name}.after.log").read_bytes()
        outcomes = re.findall(r"(?m)^(PASS|FAIL) \{", after_log.decode())
        if (before_log != after_log or outcomes.count("PASS") != passes
                or outcomes.count("FAIL") != fails):
            raise ValueError("Catalog context replay scope differs")

def check_semantic_characterizations(root, receipt, counts=None):
    """Distingue caracterización equivalente de una regresión RED/GREEN."""
    specs = audit.index_unique(receipt["characterizations"], "scope")
    counts = counts if counts is not None else {"vod_catalog_without_generic_gate": 9, "secondary_theme_surface": 2,
              "device_backend_flag_names": 5, "portal_inventory_boundary": 6}
    if set(counts) != set(specs):
        raise ValueError("Insufficient semantic characterization scope")
    source = receipt["source_revision"]
    base = receipt["base_commit"]
    for key, spec in specs.items():
        before, after = spec["before"], spec["after"]
        for prior, current in ((base, before["revision"]), (before["revision"], after["revision"]),
                               (after["revision"], source)):
            audit.git(root, "merge-base", "--is-ancestor", prior, current)
        before_paths = audit.git(root, "diff", "--name-only", before["revision"] + "^",
                                 before["revision"], "--", "xupertv-roku")
        after_paths = audit.git(root, "diff", "--name-only", after["revision"] + "^",
                                after["revision"], "--", "xupertv-roku").decode().splitlines()
        if before_paths or sorted(after_paths) != sorted(spec["product_paths"]):
            raise ValueError("Unexpected product scope for semantic refactor")
        outputs = []
        for phase in (before, after):
            path = Path(phase["path"])
            if path.is_absolute() or ".." in path.parts:
                raise ValueError("Unscoped semantic characterization")
            raw = (root / path).read_bytes()
            if (audit.digest(raw) != phase["sha256"]
                    or raw != audit.git(root, "show", f"{phase['revision']}:{path}")
                    or sum(line.startswith(b"PASS ") for line in raw.splitlines()) != counts[key]
                    or any(line.startswith(b"FAIL ") for line in raw.splitlines())):
                raise ValueError("Invalid semantic characterization evidence")
            outputs.append(raw)
        if outputs[0] != outputs[1]:
            raise ValueError("The semantic refactor changed observed behavior")


def check_player_composition(root, receipt):
    """Coteja el refactor, el aborto previo y la migración sin hardware."""
    check_semantic_characterizations(root, receipt, {
        "hardware_support_text": 4, "integer_conversion_name": 6,
        "clock_display": 5, "favorites_view": 10, "live_guide_focus": 10,
    })
    base, source = receipt["base_commit"], receipt["source_revision"]
    red, green = (receipt["codec_abort"][phase] for phase in ("red", "green"))
    product = "xupertv-roku"
    for earlier, later in ((base, red["revision"]), (red["revision"], green["revision"]),
                           (green["revision"], source)):
        audit.git(root, "merge-base", "--is-ancestor", earlier, later)
    if (audit.git(root, "diff", "--name-only", red["revision"] + "^", red["revision"], "--", product)
            or audit.git(root, "diff", "--name-only", green["revision"] + "^",
                         green["revision"], "--", product).decode().splitlines()
            != [f"{product}/source/HardwareCapabilities.brs"]):
        raise ValueError("Codec cache phases have an unexpected product delta")
    covered = {path for scope in receipt["scopes"] for path in scope["green_product_paths"]}
    covered.update(path for item in receipt["characterizations"] for path in item["product_paths"])
    covered.add(f"{product}/source/HardwareCapabilities.brs")
    if covered != set(receipt["changed_paths"]):
        raise ValueError("Player composition changed paths lack directed evidence")
    logs = []
    for phase in (red, green):
        path = phase["path"]
        if Path(path).parent != Path(PLAYER_COMPOSITION_RECEIPT).parent:
            raise ValueError("Unscoped codec storage evidence")
        raw = (root / path).read_bytes()
        if (audit.digest(raw) != phase["sha256"]
                or raw != audit.git(root, "show", f"{phase['revision']}:{path}")):
            raise ValueError("Codec storage log differs from Git")
        logs.append(raw.splitlines())
    failed, repaired = logs
    if (len(failed) != 3 or failed[:2] != repaired[:2]
            or b"'Push' is not a function" not in failed[-1]
            or len(repaired) != 5 or not all(line.startswith(b"PASS ") for line in repaired[:4])
            or repaired[-1] != b"FAILURES= 0"):
        raise ValueError("Codec storage abort or repair evidence differs")
    route_list = "build/roku-only/node/legacy_python_snapshot.json"
    before = json.loads(audit.git(root, "show", f"{base}:{route_list}"))["paths"]
    after = json.loads(audit.git(root, "show", f"{source}:{route_list}"))["paths"]
    old = "product_tasks_lan/verify_local.py"
    if (old not in before or after != [path for path in before if path != old]
            or len(after) != receipt["remaining_python"]
            or (root / "tests/roku" / old).exists()
            or not (root / ".agents/tools/roku/verify_product_tasks_loopback.py").is_file()):
        raise ValueError("Product task verifier migration inventory differs")
    folder = (root / PLAYER_COMPOSITION_RECEIPT).parent
    for extension in ("json", "http.normalized"):
        if (folder / f"before.{extension}").read_bytes() != (folder / f"after.{extension}").read_bytes():
            raise ValueError("Product task verifier outputs differ")
    transport = json.loads((folder / "after.json").read_text())
    if (transport["loopback_http_pass"] != 5 or transport["native_scenegraph"] != "NOT_RUN"
            or transport["product_startup"] != "NOT_RUN"):
        raise ValueError("Product task loopback evidence overstates qualification")


def check_characterized_split(root, receipt, previous):
    """No convierte un resultado anterior equivalente en una falla RED."""
    check_local_source_profile(root, receipt, previous, RESPONSIBILITY_SPLIT_RECEIPT)
    if receipt["scopes"]:
        raise ValueError("Behavior-preserving split cannot claim RED/GREEN cases")
    check_parallel_continuity(root, receipt)
    check_semantic_characterizations(root, receipt, {
        "settings_identity_view": 3,
        "vod_metadata_text": 8,
        "vod_display_copy": 9,
        "native_audio_identity": 7,
        "portal_response_policy": 41,
    })
    covered = {path for item in receipt["characterizations"] for path in item["product_paths"]}
    if covered != set(receipt["changed_paths"]):
        raise ValueError("Product changes lack characterization")


def check_attempts_and_media_path(root, receipt):
    """Distingue los defectos de formato de las extracciones equivalentes."""
    check_mixed_characterization(root, receipt, {
        "overlay_focus_navigation": 9, "vod_badge_layout": 8, "portal_attempt_budget": 8,
    })


def check_mixed_characterization(root, receipt, counts, verified_extra_paths=()):
    """Comprueba cobertura por ruta sin confundir los tipos de prueba."""
    check_parallel_continuity(root, receipt)
    check_semantic_characterizations(root, receipt, counts)
    cover = {path for item in receipt["characterizations"] for path in item["product_paths"]}
    cover.update(path for item in receipt["scopes"] for path in item["green_product_paths"])
    if cover | set(verified_extra_paths) != set(receipt["changed_paths"]):
        raise ValueError("Mixed product delta lacks directed evidence")



def check_local_fmp4_truncation(root, locator):
    """No equipara el éxito HTTP con continuidad ni reproducción en Roku."""
    folder = Path(locator).parent
    report = audit.read(root, str(folder / "fmp4-loopback.json"))
    validate_fmp4_truncation(report)


def validate_fmp4_truncation(report):
    """Verifica reducción y restauración del fixture, sin admitir resultados nativos."""
    case = report["fmp4FragmentTruncation"]
    endpoint = case["member"]
    responses = [row["bytes"] for row in report["requests"]
                 if row["path"] == endpoint and row["status"] == 200]
    if (report["physical"] != "NOT_RUN" or report["native_video_node"] != "NOT_RUN"
            or case["httpStatus"] != 200 or case["truncated"]["frames"] != 24
            or case["restored"]["frames"] != 48 or case["prefixPtsIdentical"] is not True
            or not 0 < case["truncatedBytes"] < case["completeBytes"]
            or responses[-2:] != [case["truncatedBytes"], case["completeBytes"]]
            or case["restored"] != report["fmp4InitLoss"]["complete"]
            or case["truncated"]["firstPts"] != case["restored"]["firstPts"]
            or case["truncated"]["lastPts"] >= case["restored"]["lastPts"]):
        raise ValueError("Local fMP4 fragment evidence differs")


def check_selection_loopback(root, locator):
    """No confunde el contraste de transporte ni su denominador con Roku."""
    folder = (root / locator).parent.relative_to(root)
    report = audit.read(root, str(folder / "direct-media-loopback.json"))
    formats = {"progressive_mp4": "mp4", "progressive_mpegts": "ts",
               "hls_mpegts": "hls", "hls_fmp4": "hls"}
    cases = audit.index_unique(report["cases"], "transport")
    if ({key: item["format"] for key, item in cases.items()} != formats
            or any(item["decode"] != "PASS" for item in cases.values())
            or report["physical"] != "NOT_RUN" or report["native_video_node"] != "NOT_RUN"):
        raise ValueError("Selection transport evidence differs")
    fmp4, mp4 = report["fmp4InitLoss"], report["directMp4Metadata"]
    missing = {"httpStatus": 404, "ffprobe": "NONZERO_EXIT"}
    if (fmp4["missing"] != dict(missing, member="/fmp4/init.mp4")
            or fmp4["complete"] != fmp4["restored"] or fmp4["restoredPtsIdentical"] is not True
            or fmp4["restored"]["frames"] != 48 or mp4["absentBody"] != missing
            or mp4["framesWithBody"] != mp4["restored"]["frames"] or mp4["framesWithBody"] != 48
            or mp4["ptsIdentical"] is not True
            or (mp4["correct"], mp4["generic"], mp4["contradictory"])
            != ("video/mp4", "application/octet-stream", "video/mp2t")):
        raise ValueError("Selection change controls differ")



def check_reference_custody(root, locator):
    """Concilia las cinco identidades sin exigir custodia privada en Git."""
    folder = (root / locator).parent.relative_to(root)
    inventory = audit.index_unique(
        audit.read(root, "doc/engineering/multiplatform-reference-inventory.json")["items"], "filename")
    observed = audit.index_unique(audit.read(root, str(folder / "custody.json")), "filename")
    transfers = audit.read(root, str(folder / "transfer.json"))["current_transfer"]
    if (len(inventory) != 5 or inventory.keys() != observed.keys()
            or any(observed[k]["sha256"] != row["sha256"] or observed[k]["bytes"] != row["bytes"]
                   for k, row in inventory.items())
            or any(item["source_files"] <= 0 for item in observed.values())
            or sum(item["source_files"] for item in observed.values()) != transfers["source_files"]
            or transfers["physical"] != "NOT_RUN" or transfers["executed_reference_code"]
            or transfers["embedded_reference_sources_in_bundle"]):
        raise ValueError("Reference custody evidence differs")



def check_codec_cache_read_abort(root, receipt):
    """Registra un aborto del intérprete, no un FAIL de una aserción."""
    spec = receipt["codec_cache_read_abort"]
    red, green = spec["red"], spec["green"]
    source = "xupertv-roku/source/HardwareCapabilities.brs"
    tree = "xupertv-roku"
    for parent, child in ((receipt["base_commit"], red["revision"]),
                          (red["revision"], green["revision"]),
                          (green["revision"], receipt["source_revision"])):
        audit.git(root, "merge-base", "--is-ancestor", parent, child)
    if (red["revision"] == green["revision"]
            or audit.git(root, "diff", "--name-only", red["revision"] + "^", red["revision"], "--", tree)
            or audit.git(root, "diff", "--name-only", green["revision"] + "^", green["revision"],
                         "--", tree).decode().splitlines() != [source]):
        raise ValueError("Codec cache abort chronology or source differs")
    logs = []
    for marker in (red, green):
        path = Path(marker["path"])
        if path.is_absolute() or ".." in path.parts:
            raise ValueError("Unscoped codec cache log")
        raw = (root / path).read_bytes()
        if (audit.digest(raw) != marker["sha256"]
                or raw != audit.git(root, "show", f"{marker['revision']}:{path}")):
            raise ValueError("Codec cache abort log differs from its revision")
        logs.append(raw.decode().splitlines())
    early, corrected = logs
    if (len(early) != 5 or early[:2] != corrected[:2] or len(corrected) != 5
            or not re.fullmatch(r"Probe\.brs\(\d+,\d+-\d+\): Attempting to retrieve property from iterable with illegal index type",
                                early[2])
            or early[3:] != ["    left: Object", "    right: Object"]
            or not all(line.startswith("PASS ") for line in corrected[:4])
            or corrected[-1] != "FAILURES= 0"):
        raise ValueError("Codec cache abort outcome differs")
    for line in corrected[:4]:
        row = json.loads(line[5:])
        if row["actual"] != row["expected"] or not row["label"]:
            raise ValueError("Invalid cache PASS record")
    return source

def check_owned_independence(root, receipt, locator):
    """Distingue los abortos del doble, el traslado exacto y la compilación local."""
    base, source = receipt["base_commit"], receipt["source_revision"]
    factory = receipt["video_factory"]
    green = factory["green"]
    product = "xupertv-roku"
    seen = audit.git(root, "diff", "--name-only", green["revision"] + "^", green["revision"],
                     "--", product).decode().splitlines()
    if seen != factory["paths"] or len(factory["red"]) != 2:
        raise ValueError("Unexpected optional factory product changes")
    for evidence in [*factory["red"], green]:
        raw = (root / evidence["path"]).read_bytes()
        if (audit.digest(raw) != evidence["sha256"]
                or raw != audit.git(root, "show", f"{evidence['revision']}:{evidence['path']}")):
            raise ValueError("Optional factory evidence differs")
        if evidence is not green:
            audit.git(root, "merge-base", "--is-ancestor", base, evidence["revision"])
            audit.git(root, "merge-base", "--is-ancestor", evidence["revision"], green["revision"])
            lines = raw.splitlines()
            if (len(lines) != 3 or not lines[0].startswith(b"PASS ")
                    or b"Attempting to set property on non-iterable value" not in lines[1]
                    or lines[2].strip() != b"left: Invalid"):
                raise ValueError("Expected fixture abort before factory guard")
        elif len(tdd_observations(root, evidence["path"])) != 7:
            raise ValueError("Unexpected optional-factory green population")
    audit.git(root, "merge-base", "--is-ancestor", green["revision"], source)

    move = receipt["desktop_move"]
    audit.git(root, "merge-base", "--is-ancestor", base, move["revision"])
    audit.git(root, "merge-base", "--is-ancestor", move["revision"], source)
    proof = audit.read(root, move["proof"])
    records = audit.index_unique(proof["sources"], "component")
    if (audit.digest((root / move["proof"]).read_bytes()) != move["sha256"]
            or proof["physical"] != "NOT_RUN" or proof["compiled"] is not False
            or proof["package_generated"] is not False or proof["historical_windows_outcomes"] != 120
            or set(records) != {"bridge", "installer"}):
        raise ValueError("Invalid Desktop source migration scope")
    from project_management_source_paths import desktop_evidence_bytes, historical_desktop_bytes

    paths = set(factory["paths"])
    for component, name in (("bridge", "XuperTvBridge.cs"), ("installer", "XuperTvInstaller.cs")):
        original = f"{product}/installer/{name}"
        destination = f"desktop/{component}/{name}"
        row = records[component]
        raw = audit.git(root, "show", f"{base}:{original}")
        if (row["path"] != destination or row["source_sha256"] != audit.digest(raw)
                or row["resource_required"] is not (component == "installer")
                or (root / original).exists()
                or raw != historical_desktop_bytes(root, original, desktop_evidence_bytes(root, original))
                or raw != audit.git(root, "show", f"{move['revision']}:{destination}")):
            raise ValueError("Desktop sources are not byte-identical after move")
        paths.add(original)
    folder = Path(locator).parent
    stage = audit.read(root, str(folder / "stage-proof.json"))
    audit.git(root, "merge-base", "--is-ancestor", source, stage["source_revision"])
    audit.git(root, "merge-base", "--is-ancestor", stage["source_revision"], "HEAD")
    staged = stage["files"]
    if (stage["package_generated"] is not False or stage["network"] is not False
            or stage["native"] != "NOT_RUN" or any(
                item.startswith("installer/") or item.endswith(("BridgeTask.brs", "BridgeTask.xml",
                "OtaKitTask.brs", "OtaKitTask.xml", "DebugScreen.brs", "DebugScreen.xml"))
                for item in staged)
            or staged["source/VideoBridgeFactory.brs"] != audit.digest(audit.git(
                root, "show", f"{stage['source_revision']}:build/roku-only/profiles/VideoBridgeFactory.brs"))
            or len(tdd_observations(root, str(folder / "owned-directplay.log"))) != 8):
        raise ValueError("Standalone stage exceeds source-only authority")
    return paths
