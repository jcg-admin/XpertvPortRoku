"""Coordina un LAB privado revisado a través de ambas admisiones vigentes."""

import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[2]
POLICY = Path("build/roku-only/qualification_gate.json")
SOURCE = "828ee74687246b2a69266b4aae5c7f09410cec69"
OUTER_AUDITOR = "build/roku/embedded_outer_admission.py"
LIBRARY_MEMBER = "lib/xupertv-lib.zip"
OID = re.compile(r"[0-9a-f]{40}")
VERSION = re.compile(r"[0-9]+\.[0-9]+\.[0-9]+")
MAX_ARCHIVE_BYTES = 32 * 1024 * 1024


def custody_target(path, root):
    """Acepta sólo un nuevo directorio en custodia POSIX privada y directa."""
    if (os.name != "posix" or not path.is_absolute() or ".." in path.parts
            or path.is_relative_to(root) or path.exists() or path.is_symlink()
            or not path.parent.is_dir() or path.parent.resolve(strict=True) != path.parent):
        raise ValueError("Expected new direct private custody outside the tooling checkout")
    parent = path.parent.stat()
    if parent.st_uid != os.geteuid() or parent.st_mode & 0o077:
        raise ValueError("Custody parent must be owner-only")
    path.mkdir(mode=0o700)
    return path


def environment(toolchain):
    """Suprime red de Git y configuración heredada del proceso padre."""
    return dict(
        PATH="/usr/bin:/bin",
        GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1", GIT_NO_REPLACE_OBJECTS="1",
        GIT_NO_LAZY_FETCH="1", GIT_ALLOW_PROTOCOL="file", GIT_TERMINAL_PROMPT="0",
        XPR_EXECUTION_LANE="private", XPR_PRIVATE_QUALIFICATION_TOOLCHAIN=str(toolchain),
        PYTHON=sys.executable, SYS_PYTHON=sys.executable, PYTHONNOUSERSITE="1", LC_ALL="C",
        GIT_AUTHOR_NAME="Nestor Monroy",
        GIT_AUTHOR_EMAIL="46802445+NestorMonroy@users.noreply.github.com",
        GIT_COMMITTER_NAME="jcg-admin",
        GIT_COMMITTER_EMAIL="169318663+jcg-admin@users.noreply.github.com",
    )


def run(repo, env, *arguments):
    return subprocess.run([str(arg) for arg in arguments], cwd=repo, env=env,
                          stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                          timeout=900, check=True).stdout


def git(repo, env, *arguments):
    return run(repo, env, "git", "-c", "core.hooksPath=/dev/null", "-c", "commit.gpgsign=false",
               "-c", "maintenance.auto=false", "-c", "gc.auto=0", *arguments)


def execute_tool(repo, env, name, *arguments):
    return run(repo, env, sys.executable, "-B", "-E", "-s", f"build/roku/{name}.py", *arguments)


def digest(raw):
    return sha256(raw).hexdigest()


def save_bytes(path, raw):
    with path.open("xb") as stream:
        stream.write(raw)
    return path


def save_json(path, data):
    return save_bytes(path, (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode())


def evidence_from_authority(result, phase, *, revision=SOURCE):
    """Rechaza resultados que no sean candidatos de política de la fase pedida."""
    if (not isinstance(result, dict) or result.get("phase") != phase
            or any(result.get(flag) is not False for flag in ("applied", "installed", "published"))
            or not isinstance(result.get("policy_candidate"), dict)
            or not isinstance(result.get("evidence"), dict)):
        raise ValueError("Unexpected private admission result")
    policy, evidence = result["policy_candidate"], result["evidence"]
    if not isinstance(policy.get("admission"), dict) or evidence.get("revision") != revision:
        raise ValueError("Admission or evidence is not bound to the LAB source")
    return policy, evidence


def validate_recipe_authority(result, reviewed_revision, authority_revision, git_blob):
    """Coteja la procedencia del ejecutor antes de registrar la admisión."""
    from verify_qualification_gate import REVIEWED_RECIPE_FILES

    receipt = result.get("recipe_authority")
    if (not isinstance(receipt, dict) or receipt.keys() != {"revision", "reviewed_revision", "files"}
            or receipt["revision"] != authority_revision
            or receipt["reviewed_revision"] != reviewed_revision):
        raise ValueError("Qualification recipe authority identity differs")
    expected = {name: digest(git_blob(name)) for name in REVIEWED_RECIPE_FILES}
    if receipt["files"] != expected:
        raise ValueError("Qualification recipe authority files differ from Git")



def stage_authority(repo, env, custody, tools_revision, phase, baseline, contract, plan, recipe,
                    extra=(), *, revision=SOURCE):
    """Genera evidencia fresca, conserva sólo la política y reaplica el Gate."""
    qualification_head = git(repo, env, "rev-parse", "HEAD").decode().strip()
    raw_result = execute_tool(
        repo, env, "verify_qualification_gate", "generate-private-admission",
        "--revision", revision, "--phase", phase, "--tools-revision", tools_revision,
        "--baseline-package", baseline,
        "--contract", contract, "--source-plan", plan, "--recipe", recipe,
        "--custody", custody, *extra)
    result = json.loads(raw_result)
    policy, evidence = evidence_from_authority(result, phase, revision=revision)
    validate_recipe_authority(
        result, tools_revision, qualification_head,
        lambda name: git(repo, env, "cat-file", "blob", f"{qualification_head}:{name}"),
    )
    evidence_file = save_json(custody / f"{phase}-evidence.json", evidence)
    committed = json.loads(git(repo, env, "cat-file", "blob", f"HEAD:{POLICY.as_posix()}"))
    if {k: v for k, v in policy.items() if k != "admission"} != {
            k: v for k, v in committed.items() if k != "admission"}:
        raise ValueError("Authority edits policy outside the admission slot")
    admitted = policy["admission"]
    if set(admitted.get("authorized_actions", [])) != {"packaging", "supervised_lab"}:
        raise ValueError("Authority cannot admit installation or stable publication")
    if admitted.get("package_authorization_sha256") != digest(contract.read_bytes()):
        raise ValueError("Authority did not pin the exact phase contract")
    save_bytes(custody / f"{phase}-admission-report.json", raw_result)
    (repo / POLICY).write_text(json.dumps(policy, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    git(repo, env, "add", "--", POLICY)
    if git(repo, env, "diff", "--cached", "--name-only").decode().splitlines() != [POLICY.as_posix()]:
        raise ValueError("Private authority must change only the policy slot")
    git(repo, env, "commit", "-q", "-m", f"Record private {phase} LAB authority",
        "-m", "Pin qualified evidence and the exact phase contract.\nDo not publish this private authority.")
    authority = git(repo, env, "rev-parse", "HEAD").decode().strip()
    for action in ("packaging", "supervised_lab"):
        pin = ("--package-authorization-sha256", admitted["package_authorization_sha256"])
        raw = execute_tool(repo, env, "verify_qualification_gate", evidence_file, "--revision",
                           revision, "--action", action, *(pin if action == "packaging" else ()))
        if json.loads(raw).get("admitted") is not True:
            raise ValueError("Committed private policy did not admit the phase")
        save_bytes(custody / f"{phase}-{action}-decision.json", raw)
    return authority, evidence_file


def verified_package(path, receipt_path, expected_scope, authority, *, revision=SOURCE):
    receipt = json.loads(receipt_path.read_bytes())
    size = path.stat().st_size
    if not 0 < size <= MAX_ARCHIVE_BYTES:
        raise ValueError("Archive exceeds the private verification bounds")
    if (receipt.get("scope") != expected_scope or receipt.get("revision") != revision
            or receipt.get("recipe_revision") != authority or receipt.get("published") is not False
            or receipt.get("runtime") != "NOT_RUN" or receipt.get("archive_verified") is not True
            or receipt.get("bytes") != size or receipt.get("sha256") != digest(path.read_bytes())):
        raise ValueError("Observed archive differs from the private writer receipt")
    return receipt


def source_plan(repo, env, custody, toolchain, *, revision=SOURCE):
    """Restaura el compilador fijado antes de ejecutar incluso un plan de fuentes."""
    from lab0010_qualification import install_tools

    with TemporaryDirectory(prefix="plan-tools-", dir=custody) as directory:
        workspace = Path(directory)
        isolated = dict(env, HOME=directory, TMPDIR=directory)
        node, _, bsc, tool_env = install_tools(toolchain, workspace, isolated, revision=revision)
        return execute_tool(repo, tool_env, "embedded_source_assembly", "--revision", revision,
                            "--node", node, "--toolchain", bsc, "--bootstrap-entry-identity")


def build_private(custody, toolchain, baseline, tools_revision, phase, *, revision=SOURCE):
    """Completa ambas fases en un clon sin remotos, sólo hasta el archivo privado."""
    if (not OID.fullmatch(tools_revision) or not toolchain.is_absolute() or not toolchain.is_dir()
            or toolchain.resolve(strict=True) != toolchain
            or not baseline.is_absolute() or not baseline.is_file()
            or baseline.is_symlink() or baseline.resolve() != baseline):
        raise ValueError("Expected exact tooling revision and direct local input paths")
    env = environment(toolchain)
    if (git(ROOT, env, "rev-parse", "HEAD").decode().strip() != tools_revision
            or git(ROOT, env, "status", "--porcelain=v1", "--untracked-files=all")):
        raise ValueError("Expected exact clean reviewed tooling checkout")
    from laboratory_profiles import select_laboratory

    profile = select_laboratory(revision)
    for name in ("lab0010_private_build.py", "lab0010_qualification.py",
                 "verify_qualification_gate.py", "laboratory_profiles.py",
                 "lab0011-profile.json", "lab0011_qualification.py", "lab0012-profile.json",
                 "lab0012_qualification.py", "lab0010_source_delta.py",
                 "lab0013-profile.json", "lab0013-cases.json", "lab0013_qualification.py"):
        path = f"build/roku/{name}"
        actual = ROOT / path
        if actual.resolve(strict=True) != actual or actual.read_bytes() != git(
                ROOT, env, "cat-file", "blob", f"{tools_revision}:{path}"):
            raise ValueError("Reviewed private orchestration differs from Git: " + path)
    git(ROOT, env, "merge-base", "--is-ancestor", profile.red_revision, revision)
    git(ROOT, env, "merge-base", "--is-ancestor", revision, tools_revision)
    policy = json.loads(git(ROOT, env, "cat-file", "blob", f"{tools_revision}:{POLICY.as_posix()}"))
    from verify_qualification_gate import require_baseline, require_reviewed_tooling

    require_reviewed_tooling(lambda *args: git(ROOT, env, *args), tools_revision, "inner")
    require_baseline(policy, baseline)
    if policy["baseline"]["sha256"] != profile.baseline_sha256:
        raise ValueError("Reviewed laboratory baseline differs from Gate")
    custody_target(custody, ROOT)
    repo = custody / "private-authority"
    git(ROOT, env, "clone", "-q", "--no-local", "--no-checkout", "--template=", str(ROOT), str(repo))
    git(repo, env, "checkout", "-q", "--detach", tools_revision)
    git(repo, env, "remote", "remove", "origin")
    if git(repo, env, "remote"):
        raise ValueError("Private authority clone must not retain a remote")

    raw_plan = source_plan(repo, env, custody, toolchain, revision=revision)
    plan = save_bytes(custody / "source-plan.json", raw_plan)
    plan_entry = json.loads(raw_plan)
    version = plan_entry["version"]
    if (not isinstance(version, str) or not VERSION.fullmatch(version)
            or plan_entry.get("source_revision") != revision
            or plan_entry.get("package_generated") is not False
            or plan_entry.get("authorization") != "NOT_CONFERRED"):
        raise ValueError("Initial Model B source plan exceeds source-only scope")
    inner_recipe = save_bytes(custody / "inner-recipe.json",
                              run(repo, env, "sh", "build/ci/embedded_library_build.sh", "recipe"))
    common = dict(profile="embedded-roku", revision=revision, version=version,
                  source_plan_sha256=digest(raw_plan))
    inner_contract = save_json(custody / "inner-contract.json", common | dict(
        phase="inner", recipe_sha256=digest(inner_recipe.read_bytes())))
    inner_authority, inner_evidence = stage_authority(
        repo, env, custody, tools_revision, "inner", baseline, inner_contract, plan, inner_recipe, revision=revision)
    inner_zip = custody / "xupertv-lib.zip"
    inner_receipt = save_bytes(custody / "inner-receipt.json", run(
        repo, env, "sh", "build/ci/embedded_library_build.sh", "build", revision, inner_evidence,
        inner_contract, plan, inner_zip))
    library = verified_package(inner_zip, inner_receipt, "roku_private_inner_library_build", inner_authority, revision=revision)
    save_bytes(custody / "inner-provenance.json", run(
        repo, env, "sh", "build/ci/embedded_inner_provenance.sh", revision, inner_authority,
        inner_evidence, inner_contract, plan, inner_recipe, inner_zip, inner_receipt))
    if phase == "inner":
        return dict(laboratory=profile.laboratory, revision=revision, inner_authority=inner_authority, inner=library,
                    outer=None, installed=False, published=False)

    auditor = save_bytes(custody / "outer-auditor.py", git(
        repo, env, "cat-file", "blob", f"{revision}:{OUTER_AUDITOR}"))
    writer = save_bytes(custody / "outer-writer-recipe.json",
                        run(repo, env, "sh", "build/ci/embedded_host_build.sh", "recipe"))
    outer_contract = save_json(custody / "outer-contract.json", common | dict(
        phase="outer", recipe_sha256=digest(auditor.read_bytes()),
        writer_recipe_sha256=digest(writer.read_bytes()), library_slot="pkg:/" + LIBRARY_MEMBER,
        library_sha256=library["sha256"], inner_authority_commit=inner_authority,
        inner_receipt_sha256=digest(inner_receipt.read_bytes())))
    additional = ("--writer-recipe", writer, "--inner-evidence", inner_evidence,
                  "--inner-contract", inner_contract, "--inner-recipe", inner_recipe,
                  "--inner-library", inner_zip, "--inner-receipt", inner_receipt)
    outer_authority, outer_evidence = stage_authority(
        repo, env, custody, tools_revision, "outer", baseline, outer_contract, plan, auditor, additional, revision=revision)
    outer_zip = custody / f"XuperTV-Roku-{version}.zip"
    outer_receipt = save_bytes(custody / "outer-receipt.json", run(
        repo, env, "sh", "build/ci/embedded_host_build.sh", "build", revision, outer_contract,
        plan, outer_evidence, inner_zip, inner_receipt, inner_contract, inner_recipe,
        inner_evidence, outer_zip))
    host = verified_package(outer_zip, outer_receipt, "roku_private_outer_host_build", outer_authority, revision=revision)
    with ZipFile(outer_zip) as archive:
        if archive.testzip() is not None or archive.read(LIBRARY_MEMBER) != inner_zip.read_bytes():
            raise ValueError("Host archive CRC or embedded library bytes differ")
    git(repo, env, "fsck", "--strict", "--no-dangling", outer_authority)
    report = dict(laboratory=profile.laboratory, revision=revision, inner_authority=inner_authority, outer_authority=outer_authority,
                  inner=library, outer=host, runtime="NOT_RUN", installed=False, published=False)
    save_json(custody / "lab-build-receipt.json", report)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--custody", required=True, type=Path)
    parser.add_argument("--toolchain", required=True, type=Path)
    parser.add_argument("--baseline-package", required=True, type=Path)
    parser.add_argument("--tools-revision", required=True)
    parser.add_argument("--source-revision", default=SOURCE, help="Exact reviewed productive cut")
    parser.add_argument("--through", choices=("inner", "outer"), default="outer")
    args = parser.parse_args()
    os.umask(0o077)
    try:
        result = build_private(args.custody, args.toolchain, args.baseline_package,
                               args.tools_revision, args.through, revision=args.source_revision)
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as error:
        parser.error(str(error))
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
