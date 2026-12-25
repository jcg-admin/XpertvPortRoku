"""Empaqueta un acta Roku y bitácoras, sin conceder aceptación automática."""
import argparse
from hashlib import sha256
import json
from pathlib import Path, PurePosixPath
import re
import zipfile

CASES = {"ROKU-LAN-HLS-VIDEO", "ROKU-LAN-HLS-AV", "ROKU-LAN-TS-AV", "ROKU-LAN-SUBRIP"}


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("report", type=Path, help="Acta JSON en el directorio de evidencias")
    cli.add_argument("output", type=Path, help="ZIP nuevo, fuera del conjunto de evidencias")
    args = cli.parse_args()
    raw = args.report.read_bytes()
    report = json.loads(raw)
    rows = report["results"]
    if len(rows) != 4 or {item["id"] for item in rows} != CASES:
        raise ValueError("Expected four unique original case IDs")
    base = args.report.absolute().parent.resolve()
    paths = {}
    for item in rows:
        state = item["result"]
        if state not in {"NOT_RUN", "PASS", "FAIL", "REVIEW"} or (state != "NOT_RUN"
                and (not item["observed"] or not item["evidence"])):
            raise ValueError(f"Missing physical case observation: {item['id']}")
        for name in item["evidence"]:
            rel = PurePosixPath(name)
            if rel.is_absolute() or ".." in rel.parts or "\\" in name or rel.parts[0] == "evidence":
                raise ValueError("Use only relative paths beside the report")
            target = base / name
            if target.resolve() != target or not target.is_file():
                raise ValueError("Attachments must be ordinary local files")
            paths[name] = target.read_bytes()
    reported = any(item["result"] != "NOT_RUN" for item in rows)
    if reported:
        for field in ("model", "roku_os_version", "roku_os_build"):
            if not report["device"][field]:
                raise ValueError(f"Missing physical identifier: {field}")
        for value in (report["channel"]["package_sha256"], report["kit"]["archive_sha256"],
                      report["kit"]["media_manifest_sha256"]):
            if not isinstance(value, str) or not re.fullmatch("[a-fA-F0-9]{64}", value):
                raise ValueError("Expected package and kit SHA-256 values")
        if not report["run_date_utc"] or not report["operator"]:
            raise ValueError("Record operator and execution time before sending")
    with zipfile.ZipFile(args.output, "x", compression=zipfile.ZIP_DEFLATED) as package:
        package.writestr("native-results.json", raw)
        for name, content in sorted(paths.items()):
            package.writestr("evidence/" + name, content)
        hashes = {f"evidence/{name}": sha256(content).hexdigest() for name, content in sorted(paths.items())}
        hashes["native-results.json"] = sha256(raw).hexdigest()
        package.writestr("submission-checksums.json", json.dumps({
            "files": hashes, "independent_adjudication_required": True,
            "execution_claimed_by_packager": False,
        }, indent=2) + "\n")
    print("Submission SHA-256:", sha256(args.output.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
