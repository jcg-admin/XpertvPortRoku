"""Coteja insumos de planificación observados sin ejecutar ni autenticar recetas."""

from hashlib import sha256
import json
from pathlib import PurePosixPath
import re

from embedded_archive_guard import (
    HOST_MEMBERS, MAX_EXPANDED_BYTES, MAX_MEMBER_BYTES, MAX_MEMBERS, NESTED_BLOCKED,
    NESTED_REQUIRED, NESTED_ROOT,
)
from embedded_library import LIBRARY_URI
from embedded_source_preflight import bind_preflight
from library_provider import MANIFEST_PATH, ROOT_PATH
from prepare_sources import admitted, remember_portable_member


MAX_OBSERVED_BYTES = 4 * 1024 * 1024


def valid_pin(value):
    """Exige un digest canónico, no un valor marcador vacío."""
    return isinstance(value, str) and value != "0" * 64 and re.fullmatch(r"[0-9a-f]{64}", value) is not None


def check_raw_pin(raw, expected, label):
    if (not isinstance(raw, bytes) or not 0 < len(raw) <= MAX_OBSERVED_BYTES
            or sha256(raw).hexdigest() != expected):
        raise ValueError(f"Observed {label} pin differs")


def check_inventory_records(inventory):
    if not isinstance(inventory, dict) or not 0 < len(inventory) <= MAX_MEMBERS:
        raise ValueError("Invalid planned source inventory")
    aliases, total = {}, 0
    for name, metadata in inventory.items():
        path = PurePosixPath(name)
        if (not name or len(name) > 240 or name != path.as_posix() or path.is_absolute()
                or any(part in (".", "..") for part in path.parts)
                or not isinstance(metadata, dict) or metadata.keys() != {"bytes", "sha256"}
                or type(metadata["bytes"]) is not int or not 0 <= metadata["bytes"] <= MAX_MEMBER_BYTES
                or not valid_pin(metadata["sha256"])):
            raise ValueError("Invalid planned source inventory member")
        remember_portable_member(name, aliases)
        total += metadata["bytes"]
    if total > MAX_EXPANDED_BYTES:
        raise ValueError("Oversized planned source inventory")


def verify_observed_inputs(source_plan, recipe, contract, *, pairs_hook):
    """Verifica bytes y punteros de fuentes; el marcador sintético no es un insumo."""
    check_raw_pin(source_plan, contract["source_plan_sha256"], "source-plan")
    check_raw_pin(recipe, contract["recipe_sha256"], "recipe")
    plan = json.loads(source_plan.decode("utf-8"), object_pairs_hook=pairs_hook)
    revision, version = contract["revision"], contract["version"]
    if (not isinstance(plan, dict) or plan.get("scope") != "roku_embedded_source_assembly_simulation"
            or plan.get("source_revision") != revision or plan.get("version") != version
            or plan.get("entry_scene") != "BootstrapScene" or plan.get("local_library_uri") != LIBRARY_URI
            or plan.get("library_payload") != "SYNTHETIC_ONLY_NOT_ZIP"
            or plan.get("runtime") != "NOT_RUN" or plan.get("authorization") != "NOT_CONFERRED"
            or any(plan.get(flag) is not False for flag in ("library_archive_present", "package_generated"))):
        raise ValueError("Observed source-plan scope, revision or version differs")
    preflight = plan.get("source_preflight")
    if not isinstance(preflight, dict):
        raise ValueError("Missing observed embedded source preflight")
    provider, host, library = (preflight.get(key) for key in ("provider_source", "host_compile", "library_compile"))
    if not all(isinstance(item, dict) for item in (provider, host, library)):
        raise ValueError("Missing observed compile roles or provider")
    if preflight != bind_preflight(revision, provider, host, library, bootstrap_identity=True):
        raise ValueError("Observed embedded source preflight differs")

    inventories = plan.get("planned_source_inventories")
    if not isinstance(inventories, dict) or inventories.keys() != {"xupertv-app", "xupertv-lib"}:
        raise ValueError("Observed source-plan roles differ")
    app, lib = inventories["xupertv-app"], inventories["xupertv-lib"]
    check_inventory_records(app)
    check_inventory_records(lib)
    if (app.keys() != HOST_MEMBERS or not NESTED_REQUIRED <= lib.keys()
            or any(not admitted(name) or name in NESTED_BLOCKED for name in lib)):
        raise ValueError("Unexpected observed embedded inventory members")
    expected_provider = {MANIFEST_PATH: lib["manifest"]["sha256"], ROOT_PATH: lib[NESTED_ROOT]["sha256"]}
    if (plan.get("planned_library_provider_files") != expected_provider
            or lib["manifest"]["sha256"] != library["manifest_sha256"]
            or app["manifest"]["sha256"] != host.get("manifest_sha256")
            or app["source/Main.brs"]["sha256"] != host["compiled_main_sha256"]):
        raise ValueError("Observed inventory and source proof hashes differ")
