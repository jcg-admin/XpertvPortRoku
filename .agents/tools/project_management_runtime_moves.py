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
    for locator in (NAMING_RECEIPT, UI_RECEIPT):
        if not (root / locator).is_file():
            continue
        receipt = audit.read(root, locator)
        current = receipt["source_revision"]
        audit.git(root, "merge-base", "--is-ancestor", revision, current)
        audit.git(root, "merge-base", "--is-ancestor", current, "HEAD")
        check_receipt_evidence(root, locator, receipt)
        revision = current
    tree = revision_app(root, revision)
    inventory = audit.git(root, "ls-tree", "-r", "--name-only", "-z", revision, "--", tree)
    expected = {item for item in inventory.decode().split("\\0") if item}
    actual = {p.relative_to(root).as_posix() for p in (root / tree).rglob("*") if p.is_file()}
    if expected != actual or any((root / name).read_bytes() != audit.git(root, "show", f"{revision}:{name}")
                                 for name in expected):
        raise ValueError("Current product source differs from the verified source receipts")
    return revision


def naming_baseline(root):
    """Distingue la evidencia histórica del árbol actual verificado."""
    return NAMING_BASELINE if verified_source_revision(root) else None
