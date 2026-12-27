"""Planea, integra y publica cadenas Git con operaciones separadas."""

import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys
from tempfile import TemporaryDirectory


SCHEMA = "xpr_git_bundle_chain_v1"
GATE = Path(__file__).resolve().with_name("git_gate.py")
OID = re.compile(r"[0-9a-f]{40}")
DIGEST = re.compile(r"[0-9a-f]{64}")
TARGET_REF = "refs/xpr/verified-bundle-target"
CHECKOUT_OPTIONS = (
    ("core.autocrlf", "--type=bool-or-str", {"true", "false", "input"}),
    ("core.eol", None, {"lf", "crlf", "native"}),
    ("core.safecrlf", "--type=bool-or-str", {"true", "false", "warn"}),
)


class IntegrationError(ValueError):
    """Rechaza el plan antes de modificar la rama."""


def process(args, repo, *, read_checkout_config=False, python_text=False):
    env = {key: value for key, value in os.environ.items()
           if not key.startswith("GIT_")}
    env.update({"GIT_TERMINAL_PROMPT": "0", "GIT_CONFIG_NOSYSTEM": "1",
                "GIT_CONFIG_GLOBAL": os.devnull, "GIT_NO_REPLACE_OBJECTS": "1",
                "GIT_NO_LAZY_FETCH": "1"})
    if read_checkout_config:
        # Consultar sólo claves explícitas; no heredar inyecciones GIT_CONFIG_*.
        env.pop("GIT_CONFIG_NOSYSTEM")
        env.pop("GIT_CONFIG_GLOBAL")
    text_options = {}
    if python_text:
        env["PYTHONIOENCODING"] = "utf-8"
        text_options["encoding"] = "utf-8"
    return subprocess.run(
        args, cwd=repo, env=env, capture_output=True, timeout=180, **text_options,
    )


def git_result(repo, *args, checkout_options=()):
    return process(["git", "-c", "protocol.allow=never", "-c",
                    "protocol.file.allow=always", "-c", f"core.hooksPath={os.devnull}",
                    "-c", "core.fsmonitor=false", "-c", "gc.auto=0",
                    "-c", "maintenance.auto=false", *checkout_options, *map(str, args)], repo)


def git(repo, *args, checkout_options=()):
    result = git_result(repo, *args, checkout_options=checkout_options)
    if result.returncode:
        raise IntegrationError(result.stderr.decode("utf-8", "replace").strip()
                               or "Git command failed")
    return result.stdout


def ancestor(repo, earlier, later):
    result = git_result(repo, "merge-base", "--is-ancestor", earlier, later)
    if result.returncode not in (0, 1):
        raise IntegrationError("Unknown commit in ancestry check")
    return result.returncode == 0


def no_duplicates(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise IntegrationError(f"Duplicate manifest field: {key}")
        result[key] = value
    return result


def matches(pattern, value):
    return isinstance(value, str) and pattern.fullmatch(value) is not None


def read_manifest(manifest):
    record = json.loads(manifest.read_text(encoding="utf-8"), object_pairs_hook=no_duplicates)
    if not isinstance(record, dict) or set(record) != {"schema", "base", "target", "bundles"}:
        raise IntegrationError("Invalid manifest fields")
    if record["schema"] != SCHEMA or not all(matches(OID, record[key]) for key in ("base", "target")):
        raise IntegrationError("Invalid manifest schema or commit")
    if not isinstance(record["bundles"], list) or not record["bundles"]:
        raise IntegrationError("Expected a nonempty bundle list")
    for entry in record["bundles"]:
        if (not isinstance(entry, dict) or set(entry) != {"path", "sha256", "base", "head"}
                or not isinstance(entry["path"], str)
                or not matches(DIGEST, entry["sha256"])
                or not all(matches(OID, entry[key]) for key in ("base", "head"))):
            raise IntegrationError("Invalid bundle entry")
    return record


def stage_bundle(entry, directory, destination):
    name = entry["path"]
    path = PurePosixPath(name)
    if (not path.parts or path.is_absolute() or ".." in path.parts
            or "\\" in name or ":" in name or path.as_posix() != name):
        raise IntegrationError("Invalid bundle path; use a relative POSIX path")
    source = directory / name
    if source.resolve(strict=True) != source or not source.is_file():
        raise IntegrationError("Bundle must be a regular file next to the manifest")
    digest = hashlib.sha256()
    with source.open("rb") as reader, destination.open("xb") as writer:
        while chunk := reader.read(1024 * 1024):
            digest.update(chunk)
            writer.write(chunk)
    calculated = digest.hexdigest()
    if entry.get("sha256", calculated) != calculated:
        raise IntegrationError(f"sha256 mismatch: {name}")
    return destination, calculated


def verify_paths(repo, revision):
    values = git(repo, "ls-tree", "-rz", "--name-only", revision).split(b"\0")
    seen = {}
    for raw in filter(None, values):
        parts = raw.decode("utf-8").split("/")
        for count in range(1, len(parts) + 1):
            path = "/".join(parts[:count])
            key = path.casefold()
            other = seen.setdefault(key, path)
            if other != path:
                raise IntegrationError(f"Windows casefold collision: {other!r}, {path!r}")


def verified_checkout_options(repo):
    """Conserva semántica EOL sin habilitar otros valores de Git config."""
    options = []
    for name, kind, allowed in CHECKOUT_OPTIONS:
        command = ["git", "config", *([kind] if kind else []), "--get", name]
        result = process(command, repo, read_checkout_config=True)
        if result.returncode == 1 and not result.stderr:
            continue
        value = result.stdout.decode("ascii").rstrip("\r\n").lower()
        if result.returncode or value not in allowed:
            raise IntegrationError(f"Unsupported Git checkout setting: {name}")
        options.extend(("-c", f"{name}={value}"))
    return tuple(options)


def current_checkout(repo, checkout_options=()):
    head = git(repo, "rev-parse", "--verify", "HEAD^{commit}").decode().strip()
    branch = git_result(repo, "symbolic-ref", "--quiet", "HEAD")
    if branch.returncode:
        raise IntegrationError("A local branch is required; detached HEAD")
    if git(repo, "status", "--porcelain=v1", "-z", "--untracked-files=all",
           "--ignore-submodules=none", checkout_options=checkout_options):
        raise IntegrationError("dirty working tree or index")
    for name in ("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge", "rebase-apply", "sequencer"):
        marker = Path(os.fsdecode(git(repo, "rev-parse", "--git-path", name).strip()))
        if (repo / marker).exists():
            raise IntegrationError(f"Git operation in progress: {name}")
    return head, branch.stdout.decode().strip()


def stage_chain(repo, record, directory, workspace):
    entries = []
    seen = {}
    pending = []
    for index, entry in enumerate(record["bundles"]):
        local, _ = stage_bundle(entry, directory, workspace / f"input-{index}.bundle")
        row = dict(entry)
        entries.append(row)
        key = row["sha256"]
        if key in seen:
            if (row["base"], row["head"]) != seen[key]:
                raise IntegrationError("Duplicate digest with conflicting metadata")
            row["status"] = "duplicate"
            continue
        seen[key] = (row["base"], row["head"])
        heads = [line.split(b" ", 1) for line in git(repo, "bundle", "list-heads", local).splitlines()]
        if not heads or any(parts[0].decode() != row["head"] for parts in heads):
            raise IntegrationError("Bundle advertised refs do not match the declared head")
        branch = next((ref for _, ref in heads if ref == b"HEAD" or ref.startswith(b"refs/heads/")), None)
        if branch is None:
            raise IntegrationError("Bundle must advertise a branch")
        pending.append((row, local, branch.decode()))
    while pending:
        deferred = []
        for row, local, branch in pending:
            if git_result(repo, "bundle", "verify", local).returncode:
                deferred.append((row, local, branch))
                continue
            already = git_result(repo, "cat-file", "-e", row["head"] + "^{commit}").returncode == 0
            git(repo, "fetch", "--no-tags", "--no-write-fetch-head", "--", local, branch)
            if (not ancestor(repo, record["base"], row["base"])
                    or not ancestor(repo, row["base"], row["head"])
                    or row["base"] == row["head"]):
                raise IntegrationError("Bundle scope does not extend its declared base")
            row["status"] = "already_available" if already else "verified"
        if len(deferred) == len(pending):
            raise IntegrationError("Missing prerequisite or invalid bundle data")
        pending = deferred
    target = record["target"]
    if git_result(repo, "cat-file", "-e", target + "^{commit}").returncode:
        raise IntegrationError("incomplete chain: declared target unavailable")
    if not ancestor(repo, record["base"], target):
        raise IntegrationError("Divergent manifest base and target")
    for row in entries:
        if not ancestor(repo, row["head"], target):
            raise IntegrationError("Bundle scope diverges from the declared target")
    return entries


def discover_chain(repo, head, source, workspace, requested):
    if not source.is_dir():
        raise IntegrationError("Expected a bundle directory")
    entries, pending, complete = [], [], []
    seen = set()
    for index, path in enumerate(sorted(source.glob("*.bundle"))):
        row = {"path": path.name}
        staged, calculated = stage_bundle(row, source, workspace / f"discovered-{index}.bundle")
        row["sha256"] = calculated
        entries.append(row)
        if calculated in seen:
            row["status"] = "duplicate"
            continue
        seen.add(calculated)
        heads = [line.split(b" ", 1) for line in git(repo, "bundle", "list-heads", staged).splitlines()]
        tips = {parts[0].decode() for parts in heads}
        if len(tips) != 1:
            raise IntegrationError("Discovered bundle must advertise one unique tip")
        row["head"], = tips
        ref = next((ref for _, ref in heads if ref == b"HEAD" or ref.startswith(b"refs/heads/")), None)
        if ref is None:
            raise IntegrationError("Bundle must advertise a branch or HEAD")
        pending.append((row, staged, ref.decode()))
    if not pending:
        raise IntegrationError("No .bundle files in the supplied directory")
    while pending:
        deferred = []
        for row, staged, ref in pending:
            if git_result(repo, "bundle", "verify", staged).returncode:
                deferred.append((row, staged, ref))
                continue
            git(repo, "fetch", "--no-tags", "--no-write-fetch-head", "--", staged, ref)
            complete.append(row)
        if len(deferred) == len(pending):
            break
        pending = deferred
    if requested is not None:
        if not re.fullmatch(r"[0-9a-f]{7,40}", requested):
            raise IntegrationError("Target must be a hexadecimal commit prefix")
        resolved = git_result(repo, "rev-parse", "--verify", requested + "^{commit}")
        if resolved.returncode:
            raise IntegrationError("incomplete or ambiguous chain: requested target unavailable")
        target = resolved.stdout.decode().strip()
        if not ancestor(repo, target, head) and not any(ancestor(repo, target, row["head"]) for row in complete):
            raise IntegrationError("incomplete chain: no verified bundle reaches the requested target")
    else:
        if pending:
            raise IntegrationError("Missing prerequisite or invalid bundle data")
        tips = {row["head"] for row in complete}
        maximal = {tip for tip in tips if not any(tip != other and ancestor(repo, tip, other) for other in tips)}
        if len(maximal) != 1:
            raise IntegrationError("divergent discovered tips; specify --target")
        target, = maximal
    for row, _, _ in pending:
        if target == row["head"]:
            raise IntegrationError("Missing prerequisite for requested target")
        row["status"] = "incomplete_unselected"
    for row in complete:
        tip = row["head"]
        if ancestor(repo, tip, head):
            row["status"] = "already_integrated"
        elif ancestor(repo, tip, target):
            row["status"] = "verified"
        elif ancestor(repo, target, tip):
            row["status"] = "extends_target"
        else:
            row["status"] = "extra_off_target"
    return target, entries


def integrate(mode, repo, manifest=None, bundle_dir=None, requested_target=None):
    root = Path(os.fsdecode(git(repo, "rev-parse", "--show-toplevel").strip())).resolve()
    if manifest is not None:
        manifest = manifest.resolve(strict=True)
        record = read_manifest(manifest)
    checkout_options = verified_checkout_options(root)
    head, branch = current_checkout(root, checkout_options)
    with TemporaryDirectory(prefix="xpr-git-integration-") as directory:
        work = Path(directory)
        lab = work / "verify"
        git(work, "clone", "--quiet", "--no-checkout", "--shared", "--", root, lab)
        if manifest is not None:
            target = record["target"]
            if requested_target and (not re.fullmatch(r"[0-9a-f]{7,40}", requested_target)
                                     or not target.startswith(requested_target)):
                raise IntegrationError("Requested target differs from external manifest")
            entries = stage_chain(lab, record, manifest.parent, work)
            base = record["base"]
            authority = "external_manifest"
            if not ancestor(lab, base, head):
                raise IntegrationError("divergent checkout: HEAD is outside the declared chain")
        else:
            target, entries = discover_chain(lab, head, bundle_dir.resolve(strict=True), work, requested_target)
            base = head
            authority = "calculated_no_external_manifest"
        integrated = ancestor(lab, target, head)
        if not integrated and not ancestor(lab, head, target):
            raise IntegrationError("divergent checkout: fast-forward is not possible")
        verify_paths(lab, target)
        git(lab, "update-ref", TARGET_REF, target)
        git(lab, "fsck", "--strict", target)
        if not integrated:
            gate = process(
                [sys.executable, "-B", str(GATE), f"{head}..{target}"],
                lab, python_text=True,
            )
            if gate.returncode:
                raise IntegrationError("Git Gate failed: " + gate.stdout + gate.stderr)
        status = "already_integrated" if integrated else "ready"
        if mode == "apply" and not integrated:
            if current_checkout(root, checkout_options) != (head, branch):
                raise IntegrationError("Checkout changed after verification")
            git(root, "fetch", "--no-tags", "--no-write-fetch-head", "--", lab, TARGET_REF)
            if current_checkout(root, checkout_options) != (head, branch):
                raise IntegrationError("Checkout changed before fast-forward")
            git(root, "merge", "--ff-only", "--no-autostash", "--no-overwrite-ignore", "--", target,
                checkout_options=checkout_options)
            if current_checkout(root, checkout_options) != (target, branch):
                raise IntegrationError("Fast-forward did not leave the expected clean checkout")
            status = "applied"
        return {"status": status, "base": base, "sha256_authority": authority, "original_head": head,
                "target": target, "branch": branch, "bundles": entries,
                "fsck": "passed", "git_gate": "not_needed" if integrated else "passed",
                "human_git_review": "pending"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("plan", "apply", "publish"))
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    inputs = parser.add_mutually_exclusive_group()
    inputs.add_argument("--manifest", type=Path)
    inputs.add_argument("--bundle-dir", type=Path)
    parser.add_argument("--target")
    args = parser.parse_args()
    if args.mode == "publish" and (args.manifest or args.bundle_dir or args.target):
        parser.error("publish does not accept bundle inputs")
    if args.mode != "publish" and not (args.manifest or args.bundle_dir):
        parser.error("plan/apply require --bundle-dir or --manifest")
    try:
        repo = args.repo.resolve(strict=True)
        if args.mode == "publish":
            from integrate_bundles_publish import publish

            root = Path(os.fsdecode(git(repo, "rev-parse", "--show-toplevel").strip())).resolve()
            report = publish(root)
        else:
            report = integrate(args.mode, repo, args.manifest, args.bundle_dir, args.target)
    except subprocess.CalledProcessError as error:
        print(json.dumps({"status": "failed", "operation": args.mode,
                          "command_exit_code": error.returncode,
                          "detail": (error.stderr or error.stdout or "").strip()}), file=sys.stderr)
        return 2
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        print(json.dumps({"status": "failed", "operation": args.mode,
                          "detail": str(error)}), file=sys.stderr)
        return 2
    print(json.dumps(report, ensure_ascii=True, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
