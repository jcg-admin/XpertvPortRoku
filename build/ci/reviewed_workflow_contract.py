"""Valida una recepción revisada en cuarentena; no publica ni ejecuta workflows."""
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from reviewed_bundle_manifest import (
    MAX_TEXT, OID, SECRET, SHA, ZERO, digest, exact_keys, matching,
    require, unique_pairs,
)
from reviewed_git_genealogy import GIT_ENV, git

TARGET = "refs/heads/intake/dot/reviewed-workflow-v2"
WORKFLOW_PATH = re.compile(r"\.github/workflows/reviewed-candidate-[a-z0-9-]+\.yml")
MAX_BUNDLE = 32 * 1024 * 1024


def check_workflow(raw):
    """Restringe la admisión a workflows de lectura; no certifica su ejecución."""
    try:
        from yaml import BaseLoader, YAMLError, load, parse
        from yaml.events import AliasEvent
    except ImportError as error:
        raise ValueError("Trusted YAML validation is required") from error

    class UniqueLoader(BaseLoader):
        def construct_mapping(self, node, deep=False):
            return unique_pairs((self.construct_object(key), self.construct_object(value))
                                for key, value in node.value)

    text = raw.decode("utf-8")
    require(not SECRET.search(text) and not re.search(r"\bsecrets\b", text, re.I),
            "Workflow cannot request credentials")
    try:
        require(not any(isinstance(event, AliasEvent) or getattr(event, "anchor", None)
                        or getattr(event, "tag", None) for event in parse(text, Loader=UniqueLoader)),
                "Workflow YAML aliases or tags are not admitted")
        doc = load(text, Loader=UniqueLoader)
    except YAMLError as error:
        raise ValueError("Invalid reviewed workflow YAML") from error
    require(isinstance(doc, dict) and doc.get("on") in ("push", "workflow_dispatch")
            and isinstance(doc.get("jobs"), dict) and bool(doc["jobs"]),
            "Unsupported reviewed workflow triggers or jobs")
    require("permissions" in doc, "Explicit workflow read permissions are required")
    for scope in (doc, *doc["jobs"].values()):
        require(isinstance(scope, dict), "Invalid reviewed workflow scope")
        permissions = scope.get("permissions", {})
        require(isinstance(permissions, dict)
                and all(key in {"contents", "actions", "checks", "pull-requests"} and value in {"read", "none"}
                        for key, value in permissions.items()), "Workflow permissions exceed read-only policy")
        require(not ({"environment", "uses", "secrets"} & scope.keys()),
                "Workflow cannot call a protected or reusable job")


def read_admission(manifest, pin, anchor, allowed_paths):
    require(manifest.is_absolute() and manifest.resolve() == manifest and manifest.is_file(),
            "Expected a direct regular admission manifest")
    with manifest.open("rb") as stream:
        raw = stream.read(128 * 1024 + 1)
    require(len(raw) <= 128 * 1024 and matching(SHA, pin) and digest(raw) == pin,
            "External workflow admission pin differs")
    record = json.loads(raw, object_pairs_hook=unique_pairs)
    require(exact_keys(record, "version base head bundle_sha256 source_ref target_ref commits")
            and type(record["version"]) is int and record["version"] == 1
            and record["source_ref"] == record["target_ref"] == TARGET
            and matching(OID, anchor) and anchor != ZERO and record["base"] == anchor
            and matching(OID, record["head"]) and record["head"] not in (anchor, ZERO)
            and matching(SHA, record["bundle_sha256"]), "Invalid reviewed workflow scope or anchor")
    commits = record["commits"]
    require(type(commits) is list and 1 <= len(commits) <= 32, "Invalid workflow history size")
    parent, seen = anchor, {anchor}
    for commit in commits:
        require(exact_keys(commit, "oid parent changes") and matching(OID, commit["oid"])
                and commit["oid"] not in seen and commit["oid"] != ZERO and commit["parent"] == parent,
                "Invalid reviewed workflow parent chain")
        changes = commit["changes"]
        require(type(changes) is list and 1 <= len(changes) <= 24, "Invalid workflow change count")
        paths = set()
        for item in changes:
            require(exact_keys(item, "path status old new mode sha256 size")
                    and matching(WORKFLOW_PATH, item["path"]) and item["path"] in allowed_paths
                    and item["path"] not in paths and item["status"] in ("A", "M")
                    and item["mode"] == "100644" and matching(OID, item["old"])
                    and (item["old"] == ZERO) == (item["status"] == "A")
                    and matching(OID, item["new"]) and item["new"] != ZERO
                    and matching(SHA, item["sha256"]) and type(item["size"]) is int
                    and 0 < item["size"] <= MAX_TEXT, "Unapproved workflow path or blob identity")
            paths.add(item["path"])
        parent = commit["oid"]
        seen.add(parent)
    require(parent == record["head"], "Reviewed workflow head differs")
    return record


def admit(trusted_repo, manifest, bundle, *, pin, anchor, allowed_paths, observed_target):
    """Prepara sólo un resultado local; las referencias observadas vienen del controlador."""
    record = read_admission(manifest, pin, anchor, allowed_paths)
    head = record["head"]
    require(observed_target in (None, head), "Workflow target drift")
    require(git(trusted_repo, "cat-file", "-t", anchor) == b"commit\n", "Anchor is not a commit")
    objects = git(trusted_repo, "rev-parse", "--path-format=absolute", "--git-path", "objects").decode().rstrip("\n")
    require(Path(objects).is_absolute() and "\n" not in objects, "Invalid trusted Git object location")
    require(bundle.is_absolute() and bundle.resolve() == bundle and bundle.is_file(),
            "Expected a direct regular workflow bundle")
    with bundle.open("rb") as stream:
        raw = stream.read(MAX_BUNDLE + 1)
    require(0 < len(raw) <= MAX_BUNDLE and digest(raw) == record["bundle_sha256"],
            "Reviewed workflow bundle bytes differ")
    header = raw.split(b"\n\n", 1)[0].splitlines()
    prerequisites = [line.split(b" ", 1)[0] for line in header if line.startswith(b"-")]
    require(prerequisites == [b"-" + anchor.encode()], "Reviewed workflow bundle prerequisite differs")
    with TemporaryDirectory(prefix="xpr-reviewed-workflow-") as work:
        root = Path(work)
        quarantine = root / "quarantine.git"
        git(root, "init", "--bare", "--template=", "--object-format=sha1", str(quarantine))
        (quarantine / "objects/info/alternates").write_text(objects + "\n", encoding="utf-8")
        snapshot = root / "incoming.bundle"
        snapshot.write_bytes(raw)
        require(git(quarantine, "bundle", "list-heads", str(snapshot)) == f"{head} {TARGET}\n".encode(),
                "Reviewed workflow bundle advertised refs differ")
        git(quarantine, "bundle", "verify", str(snapshot))
        git(quarantine, "bundle", "unbundle", str(snapshot))
        # El revisor histórico invoca Git; ejecútalo sólo desde código confiable
        # y con entorno explícito, nunca desde fuentes de la cuarentena.
        audited = subprocess.run(
            [sys.executable, "-I", "-B", "-c",
             "import json,sys; from pathlib import Path; sys.path.insert(0,sys.argv[1]); "
             "from reviewed_bundle_manifest import audit; audit(Path(sys.argv[2]),json.load(sys.stdin))",
             str(Path(__file__).resolve().parent), str(quarantine)],
            input=json.dumps(record).encode(), capture_output=True, env=GIT_ENV, timeout=60,
        )
        require(audited.returncode == 0, "Reviewed workflow history or blob audit differs")
        for commit in record["commits"]:
            for change in commit["changes"]:
                check_workflow(git(quarantine, "cat-file", "blob", change["new"]))
        require(not git(quarantine, "for-each-ref"), "Quarantine unexpectedly contains references")
        git(quarantine, "update-ref", "refs/xpr/reviewed-workflow/dry-run", head, ZERO)
    return {"action": "already_present" if observed_target == head else "would_publish",
            "anchor": anchor, "head": head, "target": TARGET, "manifest_sha256": pin,
            "published": False}
