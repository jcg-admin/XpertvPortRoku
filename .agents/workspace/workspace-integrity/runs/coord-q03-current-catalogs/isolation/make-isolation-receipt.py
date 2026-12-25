"""Registra el resultado del arnés exacto y sus límites, sin ejecutarlo."""
import hashlib
import json
from pathlib import Path

lab = Path(__file__).resolve().parent
driver = lab / "driver"
revision = "1d46b107e8f56407f8f8ebdc862860963d17285e"
exit_code = int((lab / "isolation.exit").read_text())
stdout = (lab / "isolation.log").read_text()
profiles = {}
for profile in ("diagnostic", "optimized"):
    manifest = driver / f"build/manifests/{revision}-{profile}/build-manifest.json"
    content = manifest.read_bytes()
    record = json.loads(content)
    profiles[profile] = {
        "manifest_sha256": hashlib.sha256(content).hexdigest(),
        "expected_artifacts": {name: record["artifacts"][name]
                               for name in ("Channel.zip", "Bridge.exe", "Installer.exe")},
        "exact_match_reported": f"{revision}-{profile} ZIP y ambos PE idénticos con señuelos" in stdout,
    }
print(json.dumps({
    "driver_revision": "1381215d9770598a2e87be53678bca88f1f03f60",
    "fixture_revision": revision,
    "exit_code": exit_code,
    "profiles": profiles,
    "status": "PASS" if exit_code == 0 and all(p["exact_match_reported"] for p in profiles.values()) else "FAIL",
    "logs_sha256": {name: hashlib.sha256((lab / name).read_bytes()).hexdigest()
                    for name in ("original-hashes.log", "dotnet-originals.log", "driver-preflight.log",
                                 "runtime-check.log", "roslyn-check.log", "isolation.log")},
    "runtime_provenance": "clean source build; not historical executable identity",
    "native_executables_run": False,
    "bld07_changed": False,
    "ota_performed": False,
    "remote_push": False,
}, indent=2, ensure_ascii=False))
