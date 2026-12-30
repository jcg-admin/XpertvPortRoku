"""Valida una recepción revisada en cuarentena; no publica ni ejecuta workflows."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from reviewed_bundle_manifest import (
    MAX_TEXT, OID, SECRET, SHA, ZERO, digest, exact_keys, matching,
    require, unique_pairs,
)
# No copiar siquiera variables no Git: la llave protegida llega por entorno.
GIT_ENV = {"PATH": "/usr/bin:/bin", "LANG": "C", "LC_ALL": "C",
           "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1",
           "GIT_NO_REPLACE_OBJECTS": "1", "GIT_NO_LAZY_FETCH": "1",
           "GIT_TERMINAL_PROMPT": "0", "GIT_OPTIONAL_LOCKS": "0",
           "GIT_ALLOW_PROTOCOL": ""}


def git(repo, *args):
    return subprocess.run(["/usr/bin/git", "-C", str(repo), "-c", "protocol.allow=never", *args],
                          env=GIT_ENV, check=True, capture_output=True,
                          stdin=subprocess.DEVNULL, timeout=30).stdout

TARGET = "refs/heads/intake/dot/reviewed-workflow-v2"
WORKFLOW_PATH = re.compile(r"\.github/workflows/reviewed-candidate-[a-z0-9-]+\.yml")
DRY_REF = "refs/xpr/reviewed-workflow/dry-run"
URL = "https://github.com/jcg-admin/XpertvPortRoku.git"
MAX_BUNDLE = 32 * 1024 * 1024


EXPERIMENT_BRANCH = "feature/experimental-media-engine"
ACTION = re.compile(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*@[0-9a-f]{40}")


def check_workflow(raw):
    """Admite sólo el perfil JSON de YAML, sin dependencia ni ejecución."""
    text = raw.decode("utf-8")
    require(not SECRET.search(text) and not re.search(r"\bsecrets\b", text, re.I),
            "Workflow cannot request credentials")
    def reject_constant(_):
        raise ValueError("Invalid JSON workflow constant")
    doc = json.loads(text, object_pairs_hook=unique_pairs, parse_constant=reject_constant)
    require(type(doc) is dict and set(doc) <= {"name", "on", "permissions", "jobs"},
            "Unsupported reviewed workflow fields")
    events = ({"push": {"branches": [TARGET.removeprefix("refs/heads/")]}},
              {"pull_request": {"branches": [EXPERIMENT_BRANCH]}})
    require(doc.get("on") in events and type(doc.get("jobs")) is dict and bool(doc["jobs"]),
            "Unsupported reviewed workflow trigger or branch")
    require("permissions" in doc, "Explicit workflow read permissions are required")
    for scope in (doc, *doc["jobs"].values()):
        require(type(scope) is dict, "Invalid reviewed workflow scope")
        permissions = scope.get("permissions", {})
        require(type(permissions) is dict
                and all(key in {"contents", "actions", "checks", "pull-requests"}
                        and value in ("read", "none") for key, value in permissions.items()),
                "Workflow permissions exceed read-only policy")
    for job in doc["jobs"].values():
        require(set(job) <= {"name", "runs-on", "permissions", "steps", "timeout-minutes"}
                and job.get("runs-on") == "ubuntu-24.04" and type(job.get("steps")) is list,
                "Workflow requires a fixed hosted runner and no protected or reusable job")
        for step in job["steps"]:
            require(type(step) is dict and set(step) <= {"name", "id", "run", "uses", "with", "shell", "working-directory"}
                    and ("run" in step) != ("uses" in step), "Unsupported workflow step")
            if "uses" in step:
                require(matching(ACTION, step["uses"]) and not step["uses"].endswith("@" + ZERO),
                        "Workflow action must use an exact commit pin")
            else:
                require(type(step["run"]) is str, "Workflow run command must be reviewed text")


def verify_pack_inventory(quarantine, anchor, head):
    """Exige sólo objetos alcanzables del delta; no admite carga lateral oculta."""
    wanted = set(git(quarantine, "rev-list", "--objects", "--no-object-names",
                     head, "^" + anchor).decode("ascii").splitlines())
    found = set()
    indexes = list((quarantine / "objects/pack").glob("*.idx"))
    require(indexes, "Missing quarantined workflow pack")
    for index in indexes:
        for line in git(quarantine, "verify-pack", "-v", str(index)).decode("ascii").splitlines():
            oid = line.split(" ", 1)[0]
            if matching(OID, oid):
                require(oid not in found, "Duplicate quarantined workflow object")
                found.add(oid)
    anchor_objects = set(git(quarantine, "rev-list", "--objects", "--no-object-names",
                             anchor).decode("ascii").splitlines())
    require(wanted <= found <= wanted | anchor_objects, "Unexpected quarantined workflow pack objects")
    git(quarantine, "fsck", "--strict", "--no-reflogs", "--no-dangling", head)
    gate = Path(__file__).resolve().parents[2] / ".agents/tools/git_gate.py"
    result = subprocess.run([sys.executable, "-I", "-B", str(gate), f"{anchor}..{head}"],
                            cwd=quarantine, env=GIT_ENV, capture_output=True, timeout=60)
    require(result.returncode == 0, "Reviewed workflow Git Gate rejected history")
    git(quarantine, "diff", "--check", "--no-ext-diff", anchor, head)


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


def admit(trusted_repo, manifest, bundle, *, pin, anchor, allowed_paths, observed_target, publisher=None):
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
        verify_pack_inventory(quarantine, anchor, head)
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
        git(quarantine, "update-ref", DRY_REF, head, ZERO)
        receipt = {"action": "already_present" if observed_target == head else "would_publish",
                   "anchor": anchor, "head": head, "target": TARGET, "manifest_sha256": pin,
                   "published": False}
        if publisher is not None:
            publisher(quarantine, dict(receipt))
        return receipt


def publication_git_args(head):
    """Argumentos exactos, sin autenticación ni configuración recibida."""
    common = ["-c", "http.followRedirects=false", "-c", "credential.helper=",
              "-c", "protocol.allow=never", "-c", "protocol.https.allow=always"]
    push = common + ["-c", "push.followTags=false", "-c", "push.recurseSubmodules=no",
                     "push", "--porcelain"]
    return common, push, [URL, head + ":" + TARGET]


def publish_reviewed(quarantine, receipt, transport):
    """Entrega sólo al adaptador confiable; no obtiene ni persiste credenciales."""
    anchor, head = receipt["anchor"], receipt["head"]
    require(receipt["target"] == TARGET and matching(OID, anchor) and matching(OID, head)
            and git(quarantine, "rev-parse", DRY_REF).decode().strip() == head,
            "Expected exact verified quarantine and target")
    anchor_ref = "refs/heads/" + EXPERIMENT_BRANCH
    common, push, destination = publication_git_args(head)
    def tips():
        result = transport(quarantine, common + ["ls-remote", "--refs", URL, anchor_ref, TARGET])
        seen = {}
        for line in result.decode("ascii").splitlines():
            oid, ref = line.split("\t", 1)
            require(ref in (anchor_ref, TARGET) and ref not in seen and matching(OID, oid),
                    "Unexpected remote workflow reference observation")
            seen[ref] = oid
        require(seen.get(anchor_ref) == anchor and seen.get(TARGET) in (None, head),
                "Remote workflow anchor or target drift")
        return seen.get(TARGET)

    if tips() == head:
        return "already_present"
    transport(quarantine, push + ["--dry-run"] + destination)
    require(tips() is None, "Remote reviewed workflow target changed after dry-run")
    transport(quarantine, push + destination)
    require(tips() == head, "Published workflow reference not confirmed")
    return "published"
