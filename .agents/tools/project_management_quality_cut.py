"""Coteja evidencia de Q03 y suficiencia documental sin ampliar su alcance."""

from collections import Counter
import csv
import json

import project_management_reconciliation as audit
from project_management_scoped_termination import pinned, require

KIND = "quality_and_sufficiency_dossier"
PREFIX = "XPR-TSK-ASIS-"
ROOT = ".agents/workspace/workspace-integrity/runs/coord-q03-current-catalogs/"
INTAKE = ".agents/workspace/agent-engineering/runs/coord-c04-prerequisites/"
SOURCE = "doc/project-management/planning/backlog/execution-register.json"
HISTORICAL = ".agents/workspace/workspace-integrity/runs/w03-as-is-0001/"


def checked(root, entry):
    """Identifica el artefacto versionado en el registro vigente."""
    raw = (root / entry["path"]).read_bytes()
    require(len(raw) == entry["bytes"] and audit.digest(raw) == entry["sha256"], entry["path"])
    return raw


def verify_catalogs(root):
    """Preserva la discrepancia histórica y verifica el alcance actual por bytes."""
    report = audit.read(root, ROOT + "quality-receipt.json")
    require(report["historical_tsvs_modified"] is False, "Historical snapshot boundary")
    revision = report["source_revision"]
    audit.git(root, "merge-base", "--is-ancestor", revision, "HEAD")
    tables = {}
    for name, card in report["catalogs"].items():
        old = pinned(root, card["historical_source"], revision)
        require(old == checked(root, card["historical_source"])
                and card["historical_check"]["status"] == "FAIL"
                and card["current_check"] == "PASS", name)
        checked(root, card["historical_check"]["log"])
        checked(root, card["checked_generator"])
        current = checked(root, card["current_catalog"])
        rows = list(csv.reader(current.decode().splitlines(), delimiter="\t"))
        require(len(rows) - 1 == card["rows"]["current"]
                and len(old.splitlines()) - 1 == card["rows"]["historical"], name)
        tables[name] = rows[1:]
    require(set(tables) == {"structure", "transports"}
            and all(not r[3].startswith("missing") for r in tables["structure"]), "Structure")
    primitives = {"TcpListener", "UdpClient", "TcpClient", "WebRequest", "roUrlTransfer",
                  "roStreamSocket", "AsyncCancel", "DeleteFile", "KillActiveStream"}
    require(primitives <= {r[-1] for r in tables["transports"]}, "Transports")
    static = report["static_checks"]
    require(static["xml"] == static["resources"] == "PASS"
            and static["current_missing"] == static["required_transport_primitives_missing"] == 0,
            "Static verification")
    log = checked(root, static["log"])
    require(b"15 componentes" in log and b"kit presente" in log, "Static log")
    legacy = report["legacy_synthetic"]
    log = checked(root, legacy["log"])
    require(legacy["observed"] == 8 and not legacy["activation_real"]
            and b"Ran 8 tests" in log and log.rstrip().endswith(b"OK"), "Synthetic legacy")
    return report


def verify_isolation(root):
    """Coteja ambos perfiles contra los manifiestos usados por el arnés."""
    directory = ROOT + "isolation/"
    evidence = audit.read(root, directory + "isolation-receipt.json")
    require(evidence["status"] == "PASS" and evidence["exit_code"] == 0
            and not any(evidence[k] for k in ("native_executables_run", "remote_push",
                                              "bld07_changed", "ota_performed")), "Isolation")
    logs = {name: (root / directory / name).read_bytes() for name in evidence["logs_sha256"]}
    require(all(audit.digest(raw) == evidence["logs_sha256"][k] for k, raw in logs.items()),
            "Isolation logs")
    require(b"3.12.14" in logs["runtime-check.log"]
            and b"1.3.2" in logs["runtime-check.log"], "Reconstructed Python/zlib")
    driver, fixture = evidence["driver_revision"], evidence["fixture_revision"]
    audit.git(root, "merge-base", "--is-ancestor", driver, "HEAD")
    require(set(evidence["profiles"]) == {"diagnostic", "optimized"}, "Isolation profiles")
    for profile, entry in evidence["profiles"].items():
        identity = fixture + "-" + profile
        raw = audit.git(root, "show", f"{driver}:build/manifests/{identity}/build-manifest.json")
        manifest = json.loads(raw)["artifacts"]
        require(audit.digest(raw) == entry["manifest_sha256"] and entry["exact_match_reported"]
                and identity.encode() in logs["isolation.log"]
                and set(entry["expected_artifacts"]) == {"Channel.zip", "Installer.exe", "Bridge.exe"},
                identity)
        for name, item in entry["expected_artifacts"].items():
            require(item == {k: manifest[name][k] for k in ("bytes", "sha256")}, identity)
    require(logs["isolation.log"].count("idénticos con señuelos".encode()) == 2, "Isolation log")
    return evidence


def verify_render_plan(root, report):
    """Contrasta insumos y plan con el render ya comprobado, sin reejecutarlo."""
    evidence = report["q03_02"]
    manifest = json.loads(checked(root, evidence["manifest"]))
    before = json.loads(checked(root, evidence["original_evidence"]))
    require(len(manifest["files"]) == evidence["manifest_entries"]
            and manifest["task"] == PREFIX + "Q03-02", "Original Q03 manifest")
    for entry in manifest["files"]:
        checked(root, {"path": f"{HISTORICAL}{PREFIX}Q03-02/{entry['path']}",
                       "bytes": entry["size_bytes"], "sha256": entry["sha256"]})
    render = json.loads(checked(root, evidence["qualified_render_evidence"]))
    artifact = render["tasks"][PREFIX + "C03-01"]
    require(before["qualify_when_ready"] == evidence["planned_checks"]
            and before["renders"] == before["sphinx_builds"] == evidence["original_reported_render"] == 0
            and {e["file"]: e["hashes"]["sha256"] for e in before["priority_entries"]} == artifact["x02_verified"]
            and len(artifact["x02_verified"]) == 30
            and artifact["sphinx"]["html"] == evidence["html"] == 191
            and artifact["sphinx"]["exit"] == artifact["sphinx"]["warnings"] == artifact["plantuml"]["exit"] == 0
            and artifact["plantuml"]["valid_xml"] == evidence["svg"] == 33
            and artifact["plantuml"]["outputs"] == artifact["plantuml"]["independent_outputs"]
            and not evidence["render_repeated"] and not evidence["original_profile_equivalence"], "Q03 render")
    return artifact


def verify(root, task, spec, data):
    """Valida entregables de calidad y sus límites antes de presentar aceptación."""
    key = task["id"]
    item = data["tasks"][key]
    original = audit.index_unique(json.loads(pinned(root, data["authority"]))["tasks"])[key]
    require(data["authority"]["path"] == SOURCE and not data["product_acceptance"]
            and spec["scope"] == "documentary_deliverable"
            and item["boundary"] == spec["boundary"]
            and task["acceptance"] == original["acceptance"] == item["criteria"]
            and task["dependencies"] == original["dependencies"], key)
    if key.endswith("Q03-01"):
        verify_catalogs(root)
        verify_isolation(root)
    elif key.endswith("Q03-02"):
        verify_render_plan(root, verify_catalogs(root))
    elif key.endswith("C04-01"):
        views = json.loads(checked(root, item["sufficiency"]))
        require(views["task"] == key
                and views["covered_prerequisites"] == task["dependencies"]
                and views["runtime_equivalence"] is False and views["authorized_next"] == PREFIX + "C05-01"
                and Counter(view["status"] for view in views["views"]) == {"bounded_sufficient_for_design": 9}
                and all(view["evidence"] and view["residual"] and view["blocks"] for view in views["views"]), key)
        for path in views["source_identities"]:
            checked(root, path)
    else:
        require(False, key)
