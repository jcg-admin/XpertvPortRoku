"""Restaura un corte de custodia en un Git independiente de solo objetos."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tarfile
import tempfile

SNAPSHOT_NAME = "xpr-coord-integrated-snapshot-0005.tar.xz"
GIT_LOCATION = "XpertvPortRoku-integrated/project/.git"
GATE_LOCATION = ".agents/tools/git_gate.py"
ID = re.compile(r"libfile_[0-9a-f]+")
GIT_HASH = re.compile(r"[0-9a-f]{40}")


def require(condition, problem):
    if not condition:
        raise ValueError(problem)


def digest(path):
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def run(repository, *args, check=True):
    return subprocess.run(
        ["git", "-C", str(repository), *args], capture_output=True, text=True,
        timeout=120, check=check,
    )


def git(repository, *args):
    return run(repository, *args).stdout.strip()


def verify_file(path, sha256):
    require(path.is_file() and not path.is_symlink() and digest(path) == sha256, str(path))


def inspect_bundle(path):
    with path.open("rb") as handle:
        signature = handle.readline().rstrip()
        require(signature in {b"# v2 git bundle", b"# v3 git bundle"}, "Invalid bundle")
        prerequisites, refs = [], {}
        for raw in iter(handle.readline, b""):
            if raw == b"\n":
                break
            parts = raw.rstrip().decode("utf-8").split(" ", 1)
            require(len(parts) == 2, f"Unrecognized bundle header in {path}")
            revision, name = parts
            if revision.startswith("-"):
                prerequisites.append(revision[1:])
            else:
                require(name not in refs, f"Duplicate bundle ref: {name}")
                refs[name] = revision
        require(len(prerequisites) == 1 and len(refs) == 1, str(path))
        require(all(GIT_HASH.fullmatch(x) for x in (*prerequisites, *refs.values())), str(path))
        return prerequisites[0], next(iter(refs.items()))


def recover(manifest, intake):
    snapshot = intake / SNAPSHOT_NAME
    base = manifest["base"]["revision"]
    current = base
    expected = []
    control = Path("doc/project-management/planning/backlog/coordination-work-selection.json")
    require(ID.fullmatch(manifest["base"]["snapshot_library_id"]), "Invalid snapshot Library ID")
    verify_file(snapshot, manifest["base"]["snapshot_sha256"])
    for item in manifest["bundles"]:
        name = item["file"]
        require(Path(name).name == name and ID.fullmatch(item["library_file_id"]), name)
        artifact = intake / name
        verify_file(artifact, item["sha256"])
        parent, (ref, head) = inspect_bundle(artifact)
        require(parent == current and head == item["head"], f"Manifest bundle order differs: {name}")
        expected.append((artifact, parent, ref, head, item.copy()))
        current = head
    require(current == manifest["head"] and len(expected) > 1, "Manifest tip differs")

    with tempfile.TemporaryDirectory(prefix="xpr-custody-recovery-") as directory:
        root = Path(directory)
        repository = root / "XpertvPortRoku-integrated/project"
        with tarfile.open(snapshot, "r|xz") as archive:
            for member in archive:
                if not (member.name == GIT_LOCATION or member.name.startswith(GIT_LOCATION + "/")):
                    continue
                require(member.isdir() or member.isfile(), f"Unsupported Git entry: {member.name}")
                archive.extract(member, path=root, filter="data")
        repository = repository.resolve()
        require(not (repository / ".git/objects/info/alternates").exists(), "Unexpected external object store")
        require(git(repository, "rev-parse", "HEAD") == base, "Archive base HEAD differs")
        require(run(repository, "cat-file", "-e", f"{manifest['head']}^{{commit}}", check=False).returncode != 0,
                "Cold archive already contains target")
        require(run(repository, "bundle", "verify", str(expected[-1][0]), check=False).returncode != 0,
                "Out-of-order final bundle was unexpectedly admissible")
        steps = []
        for index, (artifact, parent, ref, head, original) in enumerate(expected, 1):
            require(git(repository, "rev-parse", "HEAD") == parent, "Unexpected effective parent")
            git(repository, "bundle", "verify", str(artifact))
            destination = f"refs/custody/offline/{index}"
            git(repository, "fetch", "--no-tags", "--no-write-fetch-head", str(artifact), f"{ref}:{destination}")
            require(git(repository, "rev-parse", f"{head}^") == parent, f"Parent differs: {head}")
            require(git(repository, "rev-parse", destination) == head, "Fetched tip differs")
            git(repository, "update-ref", "--no-deref", "HEAD", head, parent)
            steps.append({**original, "parent": parent, "tree": git(repository, "rev-parse", f"{head}^{{tree}}")})
        head = git(repository, "rev-parse", "HEAD")
        tree = git(repository, "rev-parse", "HEAD^{tree}")
        require(head == manifest["head"] and tree == manifest["tree"], "Recovered identities differ")
        changed = git(repository, "rev-list", "--reverse", f"{base}..{head}").splitlines()
        require(changed == [row["head"] for row in steps], "Population differs from ordered manifest")
        strict = run(repository, "fsck", "--strict")
        gate_source = git(repository, "show", f"{head}:{GATE_LOCATION}")
        gate = subprocess.run(
            ["python3", "-B", "-", f"{base}..{head}"], input=gate_source,
            cwd=repository, capture_output=True, text=True, timeout=60, check=True,
        )
        selection = json.loads(git(repository, "show", f"{head}:{control.as_posix()}"))
        row, = [x for x in selection["items"] if x["pbi"] == "XPR-PLN-PBI-0008"]
        return {
            "criterion": row["activity"], "pbi": row["pbi"], "authority": row["authority"],
            "criterion_result": "completed_verified_for_this_increment",
            "restoration": {"base": base, "head": head, "tree": tree, "steps": steps,
                            "base_library_id": manifest["base"]["snapshot_library_id"],
                            "snapshot_sha256": manifest["base"]["snapshot_sha256"],
                            "external_object_store": False, "out_of_order_rejected": True},
            "fsck_strict_exit": strict.returncode, "git_gate_exit": gate.returncode,
            "git_gate_output": gate.stdout.splitlines(),
            "backlog_state_changed": False, "new_product_authorization": False,
            "remote_push_performed": False, "bld07_changed": False,
        }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("intake", type=Path)
    args = parser.parse_args()
    intake = args.intake.resolve()
    manifest = json.loads((intake / "xpr-post-0005-library-roundtrip.json").read_bytes())
    print(json.dumps(recover(manifest, intake), indent=2, sort_keys=True, ensure_ascii=False))


if __name__ == "__main__":
    main()
