"""Prepara versiones Roku y planes de release; no construye ni publica."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

MANIFESTS = ("xupertv-app/src/manifest", "xupertv-lib/src/manifest")
VERSION_KEYS = (b"major_version", b"minor_version", b"build_version")
SEMVER = re.compile(r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)")
CHANGELOG = Path("CHANGELOG.rst")
UNRELEASED = b"Unreleased\n----------\n"
OID = re.compile(r"[0-9a-f]{40}")


def git(*args):
    return subprocess.check_output(["git", *args])


def require(condition, message):
    if not condition:
        raise ValueError(message)


def version_tuple(value):
    require(SEMVER.fullmatch(value), "Expected a numeric X.Y.Z version")
    return tuple(map(int, value.split(".")))


def manifest_version(raw):
    values = []
    for key in VERSION_KEYS:
        matches = re.findall(rb"(?m)^" + key + rb"=([^\r\n]*)\r?$", raw)
        require(len(matches) == 1, f"Expected one {key.decode()} declaration")
        values.append(matches[0].decode("ascii"))
    version = ".".join(values)
    version_tuple(version)
    return version


def clean_revision(revision):
    require(OID.fullmatch(revision) and revision != "0" * 40,
            "Expected an exact revision")
    require(git("rev-parse", "--verify", "HEAD").decode().strip() == revision,
            "Checkout does not identify the requested revision")
    require(not git("status", "--porcelain=v1", "--untracked-files=all"),
            "Expected a clean checkout")


def manifests_at(revision):
    files = {path: git("cat-file", "blob", f"{revision}:{path}") for path in MANIFESTS}
    versions = {manifest_version(raw) for raw in files.values()}
    require(len(versions) == 1, "App and library versions differ")
    return versions.pop(), files


def plan(lane, revision, expected=None):
    clean_revision(revision)
    version, files = manifests_at(revision)
    if expected is not None:
        version_tuple(expected)
        require(expected == version, "Requested version differs from both manifests")
    tag = f"canary-v{version}-{revision}" if lane == "canary" else f"v{version}"
    found = subprocess.run(
        ["git", "show-ref", "--verify", "--quiet", f"refs/tags/{tag}"], check=False
    )
    require(found.returncode in (0, 1), "Cannot verify existing release tag")
    if found.returncode == 0:
        require(git("rev-parse", f"refs/tags/{tag}^{{commit}}").decode().strip() == revision,
                "Release tag already identifies a different revision")
    return {
        "schema": "xpr_release_plan_v1",
        "channel": lane,
        "version": version,
        "revision": revision,
        "tree": git("rev-parse", f"{revision}^{{tree}}").decode().strip(),
        "proposed_tag": tag,
        "prerelease": lane == "canary",
        "manifest_sha256": {path: sha256(raw).hexdigest() for path, raw in files.items()},
        "tag_created": False,
        "product_build": "NOT_RUN",
        "qualification": "NOT_EVALUATED",
        "publication": "NOT_AUTHORIZED",
        "deployment": "NOT_RUN",
    }


def prepare(version):
    """Modifica únicamente ambos manifiestos y el changelog revisable."""
    new = version_tuple(version)
    revision = git("rev-parse", "HEAD").decode().strip()
    clean_revision(revision)
    require(git("branch", "--show-current").decode().strip() == f"release/{version}",
            "Prepare versions only on their matching release branch")
    previous, files = manifests_at(revision)
    require(new > version_tuple(previous), "Version must increase")
    edits = {}
    for path, raw in files.items():
        working = Path(path).read_bytes()
        require(working.replace(b"\r\n", b"\n") == raw.replace(b"\r\n", b"\n"),
                f"Unexpected checkout bytes: {path}")
        for key, value in zip(VERSION_KEYS, new):
            working = re.sub(
                rb"(?m)^" + key + rb"=[^\r\n]*",
                key + b"=" + str(value).encode("ascii"), working,
            )
        require(manifest_version(working) == version, f"Version edit failed: {path}")
        edits[Path(path)] = working
    notes = CHANGELOG.read_bytes()
    lf = notes.replace(b"\r\n", b"\n")
    require(lf.count(UNRELEASED) == 1, "Expected one Unreleased changelog section")
    before, after = lf.split(UNRELEASED)
    # El primer encabezado posterior separa las notas ya versionadas.
    marker = re.search(rb"(?m)^\d+\.\d+\.\d+\n-+\n", after)
    pending = after if marker is None else after[:marker.start()]
    require(pending.strip(), "Unreleased notes must be reviewed before preparing a version")
    heading = version.encode("ascii")
    require(not re.search(rb"(?m)^" + re.escape(heading) + rb"\n-+\n", lf),
            "Version already recorded in the changelog")
    updated = before + UNRELEASED + b"\n" + heading + b"\n" + b"-" * len(heading) + b"\n" + after
    if b"\r\n" in notes:
        require(notes.count(b"\n") == notes.count(b"\r\n"), "Mixed changelog line endings")
        updated = updated.replace(b"\n", b"\r\n")
    edits[CHANGELOG] = updated
    # Se validan los tres archivos antes de cualquier escritura.
    originals = {path: path.read_bytes() for path in edits}
    changed = []
    try:
        for path, data in edits.items():
            changed.append(path)
            path.write_bytes(data)
    except OSError:
        for path in changed:
            path.write_bytes(originals[path])
        raise
    return {"previous_version": previous, "version": version,
            "changed": [path.as_posix() for path in edits],
            "committed": False, "published": False}


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    planning = commands.add_parser("plan")
    planning.add_argument("lane", choices=("canary", "stable"))
    planning.add_argument("revision")
    planning.add_argument("version", nargs="?")
    editing = commands.add_parser("prepare")
    editing.add_argument("version")
    args = parser.parse_args()
    try:
        result = (prepare(args.version) if args.command == "prepare" else
                  plan(args.lane, args.revision, args.version))
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Release plan denied: {error}") from error
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
