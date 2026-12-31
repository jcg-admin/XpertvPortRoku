"""Inspecciona una propuesta de corte; nunca concede admisión de laboratorio."""

import argparse
from hashlib import file_digest
import json
import os
import stat
from pathlib import Path
import subprocess
import sys

from laboratory_profiles import LEGACY, OID

ROOT = Path(__file__).resolve().parents[2]
CANDIDATE = Path(__file__).with_name("lab-followup-candidate.json")
FIELDS = {"schema", "status", "source_revision", "comparison_revision",
          "qualification_scope", "baseline_sha256"}


def propose_candidate(revision, comparison, git, baseline=None):
    """Prepara un manifiesto externo sin conceder autoridad ni modificar fuentes."""
    record = {
        "schema": "xpr_laboratory_candidate_v1",
        "status": "PROPOSED",
        "source_revision": revision,
        "comparison_revision": comparison,
        "qualification_scope": "integral-redesign-v1",
        "baseline_sha256": LEGACY.baseline_sha256,
    }
    validate_candidate(record, revision, git, baseline)
    return record


def validate_candidate(record, revision, git, baseline=None):
    """Coteja identidad y ascendencia; conserva separada la autoridad de admisión."""
    if (not isinstance(record, dict) or record.keys() != FIELDS
            or record["schema"] != "xpr_laboratory_candidate_v1"
            or record["status"] != "PROPOSED"
            or record["qualification_scope"] != "integral-redesign-v1"
            or record["baseline_sha256"] != LEGACY.baseline_sha256):
        raise ValueError("Invalid laboratory candidate contract")
    source, comparison = record["source_revision"], record["comparison_revision"]
    if (not all(isinstance(value, str) and OID.fullmatch(value) and value != "0" * 40
                for value in (revision, source, comparison))
            or revision != source or source == comparison):
        raise ValueError("Candidate revision differs or is not an exact distinct commit")
    for value in (source, comparison):
        if git("rev-parse", "--verify", value + "^{commit}").strip() != value.encode():
            raise ValueError("Candidate object is not an exact commit")
    git("merge-base", "--is-ancestor", comparison, source)
    if baseline is not None:
        if not baseline.is_absolute() or baseline.resolve(strict=True) != baseline or not baseline.is_file():
            raise ValueError("Expected direct absolute baseline file")
        with baseline.open("rb") as stream:
            if file_digest(stream, "sha256").hexdigest() != record["baseline_sha256"]:
                raise ValueError("Baseline package SHA-256 differs")
    return {
        "revision": source,
        "comparison_revision": comparison,
        "source_identity": "PASS",
        "ancestry": "PASS",
        "baseline": "PASS" if baseline is not None else "NOT_RUN",
        "admission": "NOT_GRANTED",
        "remaining": ["reviewed_laboratory_profile", "fresh_exact_cut_evidence",
                      "independent_authority_and_package_contract"],
    }


def git(*args):
    """Consulta sólo objetos locales sin entorno Git heredado ni injertos."""
    environment = {key: value for key, value in os.environ.items()
                   if not key.upper().startswith("GIT_")}
    environment.update(GIT_NO_REPLACE_OBJECTS="1", GIT_GRAFT_FILE=os.devnull,
                       GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0",
                       GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    return subprocess.run(
        ["git", "--no-replace-objects", "-c", "advice.graftFileDeprecated=false",
         "-c", "protocol.allow=never", *args],
        cwd=ROOT, env=environment, check=True, capture_output=True, stdin=subprocess.DEVNULL,
    ).stdout


def read_external_candidate(path):
    """Lee una propuesta externa acotada, no un enlace, dispositivo o directorio."""
    if not path.is_absolute() or path.resolve(strict=True) != path or path.is_relative_to(ROOT):
        raise ValueError("Expected direct absolute candidate outside the checkout")
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(fd, "rb") as stream:
        info = os.fstat(stream.fileno())
        if not stat.S_ISREG(info.st_mode) or info.st_size > 16384:
            raise ValueError("Expected bounded regular candidate file")
        raw = stream.read(16385)
        if len(raw) > 16384:
            raise ValueError("Candidate exceeds size limit")
    def unique_pairs(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError("Duplicate candidate field")
            result[key] = value
        return result
    return json.loads(raw, object_pairs_hook=unique_pairs)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--baseline", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--candidate", type=Path, help="External proposed manifest; does not grant admission")
    mode.add_argument("--propose", action="store_true", help="Print an unadmitted proposal")
    parser.add_argument("--comparison", help="Exact ancestor for the proposed source")
    args = parser.parse_args()
    if bool(args.comparison) != args.propose:
        parser.error("--comparison is required only with --propose")
    try:
        if args.propose:
            record = propose_candidate(args.revision, args.comparison, git, args.baseline)
            print(json.dumps(record, indent=2))
            return 0
        record = read_external_candidate(args.candidate) if args.candidate else json.loads(CANDIDATE.read_bytes())
        result = validate_candidate(record, args.revision, git, args.baseline)
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        print(str(error), file=sys.stderr)
        return 1
    print(json.dumps(result, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
