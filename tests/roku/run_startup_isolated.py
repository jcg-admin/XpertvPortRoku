"""Ejecuta exclusivamente estado de arranque; no incluye código de transporte."""
from pathlib import Path
import hashlib
import re
import subprocess
import sys
import tempfile

repo = Path(__file__).resolve().parents[2]
brs = Path(sys.argv[1]).resolve()
rev = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"], text=True).strip()
source = "XuperTV Roku vmanguangua fixed/components/29bd4.brs"
data = subprocess.check_output(["git", "-C", str(repo), "show", f"{rev}:{source}"])
names = ("init", "PlayStartupIntro", "OnIntroTimeout", "FinishIntro", "TryEnterHome", "ShowHome", "RegisterAccount")
pieces = []
for name in names:
    pattern = rb"(?im)^sub " + name.encode() + rb"\([^\n]*\)[\s\S]*?^end sub\r?\n"
    match, = re.findall(pattern, data)
    pieces.append(match)
    print("SOURCE", name, hashlib.sha256(match).hexdigest())
fixture = Path(__file__).resolve().parent.joinpath("fixtures/product-probes/startup-isolated.brs").read_bytes()
expected = {
    "account-init", "account-ota-boundary", "account-home", "account-home-once",
    "no-account-init", "no-account-registration-boundary", "no-account-ota-boundary",
    "no-account-waits",
}
assert subprocess.check_output([str(brs), "--version"], text=True).strip() == "0.45.0"
with tempfile.TemporaryDirectory(prefix="startup-lab-", dir=None) as work:
    root = Path(work)
    (root / "manifest").write_text("title=Startup probes\nmajor_version=1\nminor_version=0\nbuild_version=0\n")
    program = root / "program.brs"
    program.write_bytes(b"\n".join(pieces) + b"\n" + fixture)
    result = subprocess.run([str(brs), "-r", str(root), str(program)], capture_output=True, text=True, timeout=20)
    print(result.stdout, end="")
    print(result.stderr, end="", file=sys.stderr)
    passed = re.findall(r"(?m)^PASS\s+([\w-]+)$", result.stdout)
    diagnostic = "BRIGHTSCRIPT: ERROR: roSGNode.ObserveField: no active host node: (internal):(-1)"
    if result.stderr.splitlines() != [diagnostic, diagnostic]:
        raise SystemExit("Unexpected emulator diagnostics")
    if result.returncode != 0 or len(passed) != len(expected) or set(passed) != expected or "FAIL " in result.stdout:
        raise SystemExit("Missing or failed case")
    print(f"SUMMARY {len(passed)} PASS, 0 FAIL; revision {rev}; no native SceneGraph/HTTP/OTA execution")
