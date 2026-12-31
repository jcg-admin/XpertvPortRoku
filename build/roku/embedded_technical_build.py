"""Construye una candidata técnica privada; nunca adjudica ni instala un LAB."""

import argparse
from contextlib import contextmanager
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from prepare_sources import ROOT, runtime_entries
from build_candidate import roku_version_text
from embedded_archive_guard import inspect_embedded_archives, inspect_inner_library
from embedded_library import LIBRARY_ROLE, VERSION
from embedded_library_build import custody_path, json_bytes
from embedded_outer_readiness import project_host_members
from embedded_source_assembly import (
    MAIN, _verified_projected_library, assemble_source_members, compile_projected_library,
    inventory_bytes, project_library_sources,
)
from embedded_source_preflight import prove_embedded_sources
from embedded_zip_canonical import verify_canonical_zip
from embedded_zip_simulation import _serialize_members
from library_provider import MANIFEST_PATH, ROOT_PATH
from lab0010_qualification import NODE_ARCHIVE, install_tools
from recipe_identity import git_recipe_files


REGISTRY = "doc/project-management/planning/quality/roku-lab-builds.json"
HISTORICAL_MERGE = "56b162a6e74d121a8870551f2ec3a0976bbed418"
RECIPE_FILES = (
    "build/roku/embedded_technical_build.py", "build/roku/embedded_source_assembly.py",
    "build/roku/embedded_source_preflight.py", "build/roku/embedded_archive_guard.py",
    "build/roku/embedded_zip_canonical.py", "build/roku/embedded_zip_simulation.py",
    "build/roku/embedded_outer_readiness.py", "build/roku/compile_sources.mjs",
    "build/toolchain/bsc/package-lock.json", "build/roku/compile-profile.json",
    "build/toolchain/bsc/package.json", "build/toolchain/brs/package.json",
    "build/toolchain/brs/package-lock.json", "build/ci/embedded_technical_build.sh",
    "build/ci/python_path.sh", "build/declarative/package_channel.py",
    "build/roku-only/build_candidate.py", ".agents/tools/packages.py",
    ".agents/tools/roku_channel_root.py", ".agents/tools/git_gate.py",
    ".agents/tools/audit_historical_merge.py",
)


def digest(raw):
    return sha256(raw).hexdigest()


def git(*args):
    """Consulta objetos locales sin reemplazos, injertos ni configuración heredada."""
    env = {key: value for key, value in os.environ.items() if not key.upper().startswith("GIT_")}
    env.update(PATH="/usr/bin:/bin", GIT_NO_REPLACE_OBJECTS="1", GIT_GRAFT_FILE=os.devnull,
               GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0",
               GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    return subprocess.check_output(
        ["git", "--no-replace-objects", "-c", "protocol.allow=never",
         "-c", "core.fsmonitor=false", "-c", "advice.graftFileDeprecated=false", *args],
        cwd=ROOT, env=env, stdin=subprocess.DEVNULL, stderr=subprocess.PIPE,
    )


def blob(revision, path):
    return git("cat-file", "blob", f"{revision}:{path}")


def require_local_commit(revision):
    if git("cat-file", "-t", revision).strip() != b"commit":
        raise ValueError("Expected a local Git commit")
    if git("rev-parse", "--verify", revision + "^{commit}").strip() != revision.encode():
        raise ValueError("Expected an exact local Git commit")


def require_unused_version(version, previous, registry, tags):
    """Exige una versión creciente ausente del registro y las referencias locales."""
    if (not isinstance(version, str) or not VERSION.fullmatch(version)
            or not isinstance(previous, str) or not VERSION.fullmatch(previous)
            or tuple(map(int, version.split("."))) <= tuple(map(int, previous.split(".")))):
        raise ValueError("Technical version must advance beyond the previous LAB version")
    if (not isinstance(registry, dict) or registry.get("schema") != "xpr_roku_lab_builds_v1"
            or not isinstance(registry.get("builds"), list)
            or any(not isinstance(row, dict) or not isinstance(row.get("version"), str)
                   or not VERSION.fullmatch(row["version"])
                   for row in registry["builds"])):
        raise ValueError("Invalid laboratory version registry")
    if any(tuple(map(int, row["version"].split("."))) >= tuple(map(int, version.split(".")))
           for row in registry["builds"]):
        raise ValueError("Technical version must exceed every registered LAB version")
    pattern = re.compile(r"(?<![0-9.])" + re.escape(version) + r"(?![0-9.])")
    if any(pattern.search(tag) for tag in tags):
        raise ValueError("Technical version already occurs in a Git tag")



def require_monotonic_source_version(revision, version):
    """Preserva las versiones comprometidas desde el ancla histórica fija."""
    manifests = ("xupertv-app/src/manifest", "xupertv-lib/src/manifest")
    requested = tuple(map(int, version.split(".")))
    commits = [HISTORICAL_MERGE, *git(
        "rev-list", "--full-history", HISTORICAL_MERGE + ".." + revision,
        "--", *manifests,
    ).decode().splitlines()]
    for commit in commits:
        for path in manifests:
            # Una genealogía lateral puede preceder la creación del proyecto.
            if not git("ls-tree", "-z", commit, "--", path):
                continue
            observed = roku_version_text(blob(commit, path).decode())
            if tuple(map(int, observed.split("."))) > requested:
                raise ValueError("Technical version is below a previously committed source version")


def compose_archives(host, library, host_compile, revision, version):
    """Serializa y verifica los dos artefactos reales a partir de inventarios fuente."""
    if (roku_version_text(host["manifest"].decode()) != version
            or roku_version_text(library["manifest"].decode()) != version):
        raise ValueError("Embedded project versions differ from the requested version")
    inventory = inventory_bytes(library)
    provider = {MANIFEST_PATH: inventory["manifest"]["sha256"],
                ROOT_PATH: inventory["components/LibraryRoot.xml"]["sha256"]}
    inner = _serialize_members(library)
    verify_canonical_zip(inner)
    inspected = inspect_inner_library(inner, expected_version=version,
                                      expected_provider_files=provider,
                                      expected_library_inventory=inventory)
    identity = dict(role=LIBRARY_ROLE, revision=revision, version=version, sha256=digest(inner))
    members = assemble_source_members(
        host, host[MAIN], inner, identity, host_compile, revision=revision, version=version,
        expected_sha256=identity["sha256"], bootstrap_identity=True,
    )
    outer = _serialize_members(members)
    verify_canonical_zip(outer)
    proof = inspect_embedded_archives(
        outer, identity, expected_revision=revision, expected_version=version,
        expected_sha256=identity["sha256"], expected_provider_files=provider,
        expected_app_inventory=inventory_bytes(members), expected_library_inventory=inventory,
    )
    if proof["nested_members"] != inspected["members"]:
        raise ValueError("Nested member counts differ")
    return inner, outer, {**proof, "physical": "NOT_RUN", "published": False}


def require_no_grafts():
    """Comprueba los injertos físicos incluso al neutralizar GIT_GRAFT_FILE."""
    common = Path(git("rev-parse", "--git-common-dir").decode().strip())
    if not common.is_absolute():
        common = ROOT / common
    grafts = common / "info/grafts"
    if grafts.exists() or grafts.is_symlink():
        raise ValueError("Git grafts are not permitted")


def verify_revision(revision, previous, version):
    """Coteja un HEAD limpio y versiones comprometidas antes de escribir."""
    if os.environ.get("XPR_EXECUTION_LANE") != "private":
        raise ValueError("Select the private technical execution lane explicitly")
    if any(not isinstance(oid, str) or not re.fullmatch(r"[a-f0-9]{40}", oid)
           or oid == "0" * 40 for oid in (revision, previous)) or revision == previous:
        raise ValueError("Expected distinct exact source and previous commits")
    with isolated_tool_environment(Path("/tmp")) as env:
        if git("rev-parse", "--is-shallow-repository").strip() != b"false":
            raise ValueError("Complete Git history is required")
        if git("for-each-ref", "--format=%(refname)", "refs/replace").strip():
            raise ValueError("Replacement references are not permitted")
        require_no_grafts()
        for oid in (revision, previous):
            require_local_commit(oid)
        if git("rev-parse", "HEAD").decode().strip() != revision:
            raise ValueError("Technical build requires the exact clean HEAD")
        if git("-c", "core.fsmonitor=false", "status", "--porcelain=v1", "--untracked-files=all").strip():
            raise ValueError("Technical build requires a clean checkout")
        git("merge-base", "--is-ancestor", previous, revision)
        git("merge-base", "--is-ancestor", HISTORICAL_MERGE, previous)
        previous_versions = {roku_version_text(blob(previous, root + "/manifest").decode())
                             for root in ("xupertv-app/src", "xupertv-lib/src")}
        if len(previous_versions) != 1:
            raise ValueError("Previous project versions disagree")
        registry = json.loads(blob(revision, REGISTRY))
        prior_registry = json.loads(blob(previous, REGISTRY))
        tags = git("for-each-ref", "--format=%(refname:short)", "refs/tags").decode().splitlines()
        require_unused_version(version, previous_versions.pop(), registry, tags)
        require_monotonic_source_version(revision, version)
        prior = {(row["id"], row["version"]) for row in prior_registry["builds"]}
        current = {(row["id"], row["version"]) for row in registry["builds"]}
        if not prior <= current:
            raise ValueError("Historical laboratory versions must be preserved")
        for root in ("xupertv-app/src", "xupertv-lib/src"):
            if roku_version_text(blob(revision, root + "/manifest").decode()) != version:
                raise ValueError("Committed project manifest version differs")
        git("diff", "--check", previous, revision)
        git("fsck", "--strict", "--no-dangling")
        names = git("ls-tree", "-r", "--name-only", revision, "--", "build/roku").decode().splitlines()
        modules = tuple(name for name in names if name.endswith(".py")
                        and not name.rsplit("/", 1)[-1].startswith("test_"))
        files = tuple(dict.fromkeys((*RECIPE_FILES, *modules)))
        recipe = git_recipe_files(revision, files, checkout=ROOT)
        for selection in (HISTORICAL_MERGE, previous + ".." + revision):
            subprocess.run([sys.executable, "-B", "-E", "-s", str(ROOT / ".agents/tools/git_gate.py"),
                            selection], cwd=ROOT, env=env, check=True,
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE, stdin=subprocess.DEVNULL)
    return dict(revision=revision, previous=previous, version=version,
                git_gate="PASS", fsck="PASS", registry_version_unused=True,
                recipe_files=recipe)


@contextmanager
def isolated_tool_environment(work):
    """Evita inyecciones Git, Node o npm durante la restauración sin red."""
    original = os.environ.copy()
    clean = dict(PATH="/usr/bin:/bin", HOME=str(work), TMPDIR=str(work), LANG="C",
                 LC_ALL="C", XPR_EXECUTION_LANE="private", PYTHONNOUSERSITE="1",
                 GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
                 GIT_NO_REPLACE_OBJECTS="1", GIT_GRAFT_FILE=os.devnull,
                 GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    os.environ.clear()
    os.environ.update(clean)
    try:
        yield clean
    finally:
        os.environ.clear()
        os.environ.update(original)


def require_toolchain(root):
    """Sólo acepta custodia local directa; npm ci verifica los locks y su caché."""
    if (not root.is_absolute() or root.resolve(strict=True) != root or not root.is_dir()
            or root.is_relative_to(ROOT)):
        raise ValueError("Expected direct private offline toolchain custody")
    info = root.stat()
    if info.st_uid != os.geteuid() or info.st_mode & 0o077:
        raise ValueError("Expected owner-only offline toolchain custody")
    for directory, dirs, files in os.walk(root, followlinks=False):
        if any((Path(directory) / name).is_symlink() for name in (*dirs, *files)):
            raise ValueError("Offline toolchain custody must not contain symlinks")
    for name in ("node.tgz", "brs/package.json", "brs/package-lock.json",
                 "bsc/package.json", "bsc/package-lock.json"):
        if not (root / name).is_file():
            raise ValueError("Missing pinned offline toolchain input: " + name)
    if not (root / "cache/_cacache").is_dir():
        raise ValueError("Missing offline npm cache")


def build_technical(revision, previous, version, toolchain, custody):
    """Construye sólo en custodia privada; no evalúa ni concede la admisión física."""
    identity = verify_revision(revision, previous, version)
    require_toolchain(toolchain)
    archive = custody_path(custody / f"XuperTV-Roku-{version}.zip",
                           expected_name=f"XuperTV-Roku-{version}.zip")
    receipt = custody_path(custody / f"XuperTV-Roku-{version}.technical.json",
                           expected_name=f"XuperTV-Roku-{version}.technical.json")
    with TemporaryDirectory(prefix=".technical-tools-", dir=custody) as directory:
        work = Path(directory)
        with isolated_tool_environment(work) as env:
            node, _, bsc, _ = install_tools(toolchain, work, env, revision=revision)
            preflight = prove_embedded_sources(revision, node, bsc, bootstrap_identity=True)
            host = project_host_members(revision)
            _, entries = runtime_entries(revision)
            library = project_library_sources(revision, entries)
            library_inventory = inventory_bytes(library)
            plan = dict(scope="roku_embedded_source_assembly_simulation", source_revision=revision,
                        version=version, planned_source_inventories={"xupertv-lib": library_inventory},
                        planned_library_provider_files={
                            MANIFEST_PATH: library_inventory["manifest"]["sha256"],
                            ROOT_PATH: library_inventory["components/LibraryRoot.xml"]["sha256"],
                        })
            projected = compile_projected_library(revision, plan, node, bsc)
            _verified_projected_library(revision, plan)
            first = compose_archives(host, library, preflight["host_compile"], revision, version)
            second = compose_archives(host, library, preflight["host_compile"], revision, version)
    if first != second:
        raise ValueError("Repeated technical composition differs")
    inner, outer, proof = first
    recipe = identity.pop("recipe_files")
    report = dict(
        scope="roku_private_technical_candidate", **identity,
        authorization="NOT_CONFERRED", qualification="NOT_GRANTED", physical="NOT_RUN",
        installed=False, published=False, reproducible=True, archive_verified=True,
        outer_sha256=digest(outer), outer_bytes=len(outer),
        library_sha256=digest(inner), library_bytes=len(inner),
        outer_members=proof["outer_members"], library_members=proof["nested_members"],
        host_inventory=inventory_bytes(host), library_inventory=library_inventory,
        recipe_sha256=digest(json_bytes(recipe)), recipe_files=recipe,
        toolchain=dict(node="22.16.0", npm="10.9.2", brs="0.45.0", brighterscript="0.73.9",
                       node_archive_sha256=NODE_ARCHIVE,
                       python=sys.version),
        source_preflight=preflight, projected_library_compile=projected,
    )
    with TemporaryDirectory(prefix=".technical-candidate-", dir=custody) as directory:
        temp = Path(directory)
        staged_archive, staged_receipt = temp / archive.name, temp / receipt.name
        staged_archive.write_bytes(outer)
        staged_receipt.write_bytes(json_bytes(report))
        staged_archive.chmod(0o600)
        staged_receipt.chmod(0o600)
        if digest(staged_archive.read_bytes()) != report["outer_sha256"]:
            raise ValueError("Staged technical archive differs")
        custody_path(archive, expected_name=archive.name)
        custody_path(receipt, expected_name=receipt.name)
        os.link(staged_archive, archive)
        try:
            os.link(staged_receipt, receipt)
        except OSError:
            if archive.exists() and os.path.samefile(staged_archive, archive):
                archive.unlink()
            raise
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("revision", "previous", "version"):
        parser.add_argument(f"--{name}", required=True)
    for name in ("toolchain", "custody"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    args = parser.parse_args()
    try:
        result = build_technical(args.revision, args.previous, args.version,
                                 args.toolchain, args.custody)
    except (KeyError, OSError, ValueError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps({key: result[key] for key in (
        "scope", "revision", "version", "outer_sha256", "library_sha256",
        "authorization", "qualification", "physical", "installed", "published",
    )}, indent=2))


if __name__ == "__main__":
    main()
