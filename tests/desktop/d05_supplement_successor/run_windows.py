"""Verifica el kit y conserva evidencia cruda; no concede aceptación por sí solo."""
import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parent
PRODUCT = "eb50561fb574a9afc49da09e70c25324618117fa"
MARKERS = {
    "acl_denial": "PASS ACL denial and recovery",
    "abrupt_child_reopen": "PASS abrupt fixture interruption and recovery",
}


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def verify_kit(archive, expected):
    """Compara el ZIP autorizado, su manifiesto y los bytes extraídos."""
    if not re.fullmatch("[0-9a-fA-F]{64}", expected):
        raise ValueError("Supply the independently delivered archive SHA-256")
    digest = sha(archive.read_bytes())
    if digest != expected.lower():
        raise ValueError("Unexpected outer ZIP")
    manifest = ROOT / "kit-checksums.sha256"
    with zipfile.ZipFile(archive) as book:
        names = [i.filename for i in book.infolist() if not i.is_dir()]
        if len(names) != len(set(names)) or book.testzip() is not None:
            raise ValueError("Duplicate or damaged members")
        if book.read(manifest.name) != manifest.read_bytes():
            raise ValueError("Local manifest differs from ZIP")
        covered = set()
        for line in manifest.read_text(encoding="utf-8").splitlines():
            wanted, name = line.split(maxsplit=1)
            rel = PurePosixPath(name)
            if (rel.is_absolute() or ".." in rel.parts or "\\" in name or name in covered
                    or not re.fullmatch("[A-Za-z0-9_./ -]+", name)):
                raise ValueError("Unexpected manifest path")
            covered.add(name)
            path = ROOT / name
            raw = path.read_bytes()
            if path.resolve() != path.absolute() or sha(raw) != wanted or book.read(name) != raw:
                raise ValueError(f"Unexpected extracted file: {name}")
        if covered != set(names) - {manifest.name}:
            raise ValueError("Manifest does not bind all executable and fixture inputs")
    return digest


def validate_observations(rows, dotnet_release, case):
    """Acredita la forma y consistencia del acta, no sustituye la revisión."""
    target = sha(bytes((14, 25, 36)))
    sentinel = sha(b"foreign")
    keyed = {(r.get("case"), r["stage"], r.get("variant", r.get("target"))): r for r in rows}
    env = keyed.get((None, "environment", None), {})
    if case not in MARKERS:
        raise ValueError("Unknown case")
    required = {"acl_denial": 6, "abrupt_child_reopen": 9}[case]
    valid = (len(keyed) == len(rows) == required and
             all(subject in (None, case) for subject, _, _ in keyed) and
             env == {"stage": "environment", "filesystem": "NTFS", "net48_release": dotnet_release,
                     "scoped_fixture_only": True, "campaign_0007_started": False})
    acl = keyed.get(("acl_denial", "denied_reopen", None), {})
    recovery = keyed.get(("acl_denial", "restored_recovery", None), {})
    cleanup = keyed.get(("acl_denial", "cleanup", None), {})
    acl_verified = (acl.get("win32_code") == 5 and acl.get("pending_entries") == acl.get("journal_entries") == 1 and
                    acl.get("diagnostic_basename") == "owned.bin" and acl.get("identity_preserved") is True and
                    acl.get("owned_sha256_before") == acl.get("owned_sha256_while_denied") == target and
                    all(recovery.get(k) is True for k in ("file_acl_restored", "directory_acl_restored",
                        "owned_file_retired", "second_retry_silent", "sentinel_unchanged")) and
                    recovery.get("pending_after_retry") == recovery.get("journal_entries_after_retry") == 0 and
                    recovery.get("sentinel_sha256") == sentinel and cleanup.get("fixture_root_removed") is True)
    for resource in ("owned_file", "fixture_directory"):
        restore = keyed.get(("acl_denial", "acl_restore_check", resource), {})
        fingerprint = restore.get("baseline_dacl_fingerprint") or ""
        initial_count = restore.get("baseline_dacl_count")
        acl_verified &= (restore.get("verified") is True
                         and restore.get("introduced_explicit_rule_count") == 0
                         and restore.get("raw_ordered_dacl_equal") is True
                         and restore.get("dacl_flags_equal") is True
                         and type(restore.get("sddl_equal")) is bool
                         and type(initial_count) is int and initial_count >= 0
                         and initial_count == restore.get("restored_dacl_count")
                         and isinstance(fingerprint, str) and re.fullmatch("[a-f0-9]{64}", fingerprint) is not None
                         and fingerprint == restore.get("restored_dacl_fingerprint"))
    abrupt = True
    for variant in ("original_owned", "equal_byte_successor"):
        checkpoint = keyed.get(("abrupt_child_reopen", "checkpoint", variant), {})
        ended = keyed.get(("abrupt_child_reopen", "terminated", variant), {})
        reopened = keyed.get(("abrupt_child_reopen", "fresh_journal_recovery", variant), {})
        removed = keyed.get(("abrupt_child_reopen", "cleanup", variant), {})
        exit_code = ended.get("child_exit_code")
        abrupt &= (checkpoint.get("flushed_marker") == "FLUSHED" and
                   checkpoint.get("marker_matches_expected_child") is True and
                   checkpoint.get("child_alive_at_checkpoint") is True and
                   checkpoint.get("journal_entries") == 1 and checkpoint.get("owned_sha256") == target and
                   ended.get("child_exited") is True and type(exit_code) is int and exit_code not in {0, 1, 2} and
                   ended.get("graceful_child_exit_code") == 2 and reopened.get("child_exit_code") == exit_code and
                   reopened.get("lease_reacquired") is True and reopened.get("journal_entries_after_retry") == 0 and
                   reopened.get("owned_sha256_at_checkpoint") == target and
                   reopened.get("sentinel_unchanged") is True and reopened.get("sentinel_sha256") == sentinel and
                   removed.get("fixture_root_removed") is True)
        if variant == "original_owned":
            abrupt &= reopened.get("original_removed_without_replacement") is True
        else:
            abrupt &= (reopened.get("successor_identity_distinct") is True and
                       reopened.get("successor_identity_preserved") is True and reopened.get("successor_sha256") == target)
    return bool(valid and (acl_verified if case == "acl_denial" else abrupt))


def execute_case(program, case, dotnet_release, invoke=subprocess.run):
    """Un problema de un proceso no invalida el resultado del otro."""
    timeout = False
    try:
        run = invoke([str(program), "--approved-d05-fixtures", case], cwd=ROOT,
                     capture_output=True, timeout=150, check=False)
        stdout, stderr, exit_code = run.stdout, run.stderr, run.returncode
    except subprocess.TimeoutExpired as error:
        stdout, stderr = error.stdout or b"", error.stderr or b""
        exit_code, timeout = None, True
    except OSError as error:
        stdout, stderr, exit_code = b"", str(error).encode(), None
    lines = stdout.decode("utf-8", "replace").splitlines()
    try:
        observations = [json.loads(line[4:]) for line in lines if line.startswith("OBS ")]
        validated = validate_observations(observations, dotnet_release, case)
    except (ValueError, TypeError, KeyError, AttributeError):
        validated = False
    markers = [line for line in lines if line.startswith("PASS ")]
    passed = exit_code == 0 and not timeout and not stderr and validated and markers == [MARKERS[case]]
    report = {"id": case, "observed": "PASS" if passed else "REVIEW",
              "exit_code": exit_code, "timed_out": timeout, "stdout_sha256": sha(stdout),
              "stderr_sha256": sha(stderr), "observation_validation": validated}
    return report, stdout, stderr


def collect_cases(program, cases, dotnet_release, invoke=subprocess.run):
    """Devuelve todos los expedientes en procesos e identidades independientes."""
    return [execute_case(program, case, dotnet_release, invoke) for case in cases]


def run_windows(destination, kit_sha, cases):
    """Ejecuta sólo los fixtures seleccionados y empaqueta los originales por caso."""
    if os.name != "nt":
        raise ValueError("Windows only; use --verify-only for byte verification")
    import winreg

    with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE,
                        r"SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full") as key:
        dotnet_release, _ = winreg.QueryValueEx(key, "Release")
    if dotnet_release < 528040:
        raise ValueError(".NET Framework 4.8 or newer is required")
    program = ROOT / "D05Supplement.exe"
    runs = collect_cases(program, cases, dotnet_release)
    results = [report for report, _, _ in runs]
    env = {"schema": "d05_case_isolation", "product_fixture_revision": PRODUCT,
           "archive_sha256": kit_sha, "executable_sha256": sha(program.read_bytes()),
           "dotnet_release": dotnet_release, "recorded_utc": datetime.now(timezone.utc).isoformat(),
           "results": results, "requires_independent_adjudication": True, "campaign_0007_reexecuted": False}
    with zipfile.ZipFile(destination, "x", compression=zipfile.ZIP_DEFLATED) as package:
        for report, stdout, stderr in runs:
            case = report["id"]
            package.writestr(case + "/stdout.log", stdout)
            package.writestr(case + "/stderr.log", stderr)
        package.writestr("execution.json", json.dumps(env, indent=2) + "\n")
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", required=True, type=Path)
    parser.add_argument("--expected-sha256", required=True)
    options = parser.add_mutually_exclusive_group(required=True)
    options.add_argument("--verify-only", action="store_true")
    options.add_argument("--approved-output", type=Path)
    parser.add_argument("--case", choices=tuple(MARKERS))
    args = parser.parse_args()
    digest = verify_kit(args.archive, args.expected_sha256)
    print(f"Verified kit SHA-256: {digest}")
    if args.verify_only:
        print("NOT_RUN: verification only")
    else:
        if args.approved_output.exists() or args.approved_output.suffix.lower() != ".zip":
            parser.error("--approved-output must be a new .zip file")
        print(json.dumps(run_windows(args.approved_output, digest, [args.case] if args.case else tuple(MARKERS)), indent=2))


if __name__ == "__main__":
    main()
