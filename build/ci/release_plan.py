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
MAX_CANARY_PLAN_BYTES = 64 * 1024
MAX_REHEARSAL_BYTES = 1024 * 1024
MAX_CHANGELOG_COMMITS = 4096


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


def unique_fields(pairs):
    """Rechaza recibos JSON ambiguos, también en los objetos anidados."""
    fields = {}
    for key, value in pairs:
        require(key not in fields, "Duplicate canary field")
        fields[key] = value
    return fields


def read_plan(path, max_bytes):
    require(path.is_file(), "Expected a regular canary plan file")
    with path.open("rb") as stream:
        raw = stream.read(max_bytes + 1)
    require(0 < len(raw) <= max_bytes, "Invalid canary plan size")
    return raw, json.loads(raw.decode("utf-8"), object_pairs_hook=unique_fields)


def same_plan(observed, expected):
    # Igualdad JSON tipada: Python considera False == 0.
    return json.dumps(observed, sort_keys=True) == json.dumps(expected, sort_keys=True)


def check_promotion(revision, canary_path, baseline=None):
    """Coteja el plan revisado con Git; no admite ni publica un release."""
    if baseline is None:
        candidate_plan = plan("canary", revision)
        raw, observed = read_plan(canary_path, MAX_CANARY_PLAN_BYTES)
        require(same_plan(observed, candidate_plan),
                "Canary plan does not match the exact candidate")
        schema = "xpr_release_promotion_check_v1"
        digest_key = "canary_plan_sha256"
    else:
        regenerated = rehearse(baseline, revision)
        candidate_plan = regenerated["canary_plan"]
        raw, observed = read_plan(canary_path, MAX_REHEARSAL_BYTES)
        require(same_plan(observed, regenerated),
                "Rehearsal does not match the exact baseline and candidate")
        schema = "xpr_release_rehearsal_check_v1"
        digest_key = "rehearsal_sha256"
    return {
        "schema": schema,
        "source_plan_matches": True,
        digest_key: sha256(raw).hexdigest(),
        "stable_plan": plan("stable", revision, candidate_plan["version"]),
    }


def exact_commit(revision):
    if not OID.fullmatch(revision) or revision == "0" * 40:
        return False
    result = subprocess.run(
        ["git", "-c", "protocol.allow=never", "cat-file", "-t", revision],
        capture_output=True, check=False,
    )
    return result.returncode == 0 and result.stdout.strip() == b"commit"


def draft_changelog(baseline, candidate):
    """Genera notas preliminares desde objetos Git, sin modificar archivos."""
    require(exact_commit(baseline) and exact_commit(candidate),
            "Expected exact baseline and candidate commits")
    require(git("rev-parse", "--is-shallow-repository").strip() == b"false",
            "Expected complete Git history for the changelog")
    ancestry = subprocess.run(
        ["git", "-c", "protocol.allow=never", "merge-base", "--is-ancestor", baseline, candidate],
        check=False,
    )
    require(baseline != candidate and ancestry.returncode == 0,
            "Expected a strict ancestral baseline")
    raw = git("-c", "protocol.allow=never", "log", "--no-notes",
              "--no-show-signature", "--no-decorate", "--no-color", "--encoding=UTF-8",
              f"--max-count={MAX_CHANGELOG_COMMITS + 1}", "-z", "--format=%H%x00%s",
              f"{baseline}..{candidate}", "--")
    fields = raw.split(b"\x00")
    require(len(fields) > 1 and len(fields) % 2 == 1 and fields[-1] == b"",
            "Expected delimited changelog commits")
    entries = {}
    for commit, subject in zip(fields[0:-1:2], fields[1:-1:2]):
        oid = commit.decode("ascii")
        require(OID.fullmatch(oid) and oid not in entries, "Invalid changelog commit identity")
        entries[oid] = subject.decode("utf-8")
    require(len(entries) <= MAX_CHANGELOG_COMMITS, "Changelog range exceeds the commit limit")
    return {
        "schema": "xpr_changelog_draft_v1",
        "status": "DRAFT",
        "baseline": baseline,
        "candidate": candidate,
        "order": "commit_oid_ascending",
        "commits": [{"commit": oid, "subject": entries[oid]} for oid in sorted(entries)],
    }


def render_report(report):
    return json.dumps(report, indent=2, sort_keys=True) + "\n"


def rehearse(baseline, candidate):
    """Reúne planes reproducibles, sin comprobar la admisión o publicar."""
    report = {
        "schema": "xpr_release_rehearsal_v1",
        "canary_plan": plan("canary", candidate),
        "changelog_draft": draft_changelog(baseline, candidate),
    }
    require(len(render_report(report).encode("utf-8")) <= MAX_REHEARSAL_BYTES,
            "Rehearsal exceeds the evidence size limit")
    return report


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
    promotion = commands.add_parser("check-promotion")
    promotion.add_argument("revision")
    promotion.add_argument("canary_plan", type=Path)
    promotion.add_argument("baseline", nargs="?")
    drafting = commands.add_parser("draft-changelog")
    drafting.add_argument("baseline")
    drafting.add_argument("candidate")
    rehearsal = commands.add_parser("rehearse")
    rehearsal.add_argument("baseline")
    rehearsal.add_argument("candidate")
    editing = commands.add_parser("prepare")
    editing.add_argument("version")
    args = parser.parse_args()
    try:
        if args.command == "prepare":
            result = prepare(args.version)
        elif args.command == "check-promotion":
            result = check_promotion(args.revision, args.canary_plan, args.baseline)
        elif args.command == "draft-changelog":
            result = draft_changelog(args.baseline, args.candidate)
        elif args.command == "rehearse":
            result = rehearse(args.baseline, args.candidate)
        else:
            result = plan(args.lane, args.revision, args.version)
    except (ValueError, OSError, RecursionError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Release plan denied: {error}") from error
    print(render_report(result), end="")


if __name__ == "__main__":
    main()
