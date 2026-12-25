"""Empaqueta bitácoras y resultados manuales; no los adelanta ni los valida físicamente."""

import argparse
import json
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile

EXPECTED = {"XPR-LAB-TASK-VOD", "XPR-LAB-TASK-SRT"}


def pack(manifest, output):
    """Exige evidencias presentes y registra exactamente el acta suministrada."""
    root = manifest.resolve(strict=True).parent
    data = json.loads(manifest.read_bytes())
    cases = data["results"]
    if len(cases) != len(EXPECTED) or {case["id"] for case in cases} != EXPECTED:
        raise ValueError("Unexpected native case population")
    files = {}
    for case in cases:
        status = case["status"]
        if status not in {"PASS", "FAIL", "NOT_RUN"}:
            raise ValueError("Unknown native status")
        if status != "NOT_RUN":
            if (not case["observed"] or not case["evidence"]
                    or not all(data["device"].get(key) for key in ("model", "roku_os", "build"))
                    or not all(re.fullmatch("[0-9a-f]{64}", data.get(key) or "")
                               for key in ("kit_sha256", "package_sha256", "identities_sha256"))):
                raise ValueError("Executed case is missing identity, outcome or evidence")
        for name in case["evidence"]:
            if not re.fullmatch(r"[\w.-]+\.(?:log|txt|json|png|jpe?g)", name) or name == "native-results.json":
                raise ValueError("Expected a simple evidence filename")
            path = root / name
            if path.is_symlink() or not path.is_file() or not path.stat().st_size:
                raise ValueError("Missing evidence file")
            files[name] = path
    with ZipFile(output, "x", ZIP_DEFLATED) as result:
        result.write(manifest, "native-results.json")
        for name, path in sorted(files.items()):
            result.write(path, name)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("manifest", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    pack(args.manifest, args.output)
