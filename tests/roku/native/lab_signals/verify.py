"""Verifica señales opt-in de la aplicación completa, sin crear un paquete."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
NATIVE = HERE.parent
REPO = HERE.parents[3]
BUILD = REPO / "build/roku-only"
sys.path[:0] = [str(NATIVE), str(BUILD)]

import check_future_overlays as replay
from evaluate_live_profile import PLAYER, overlay
from live_profile.position_info_stage import append_position_info
from telemetry import parse_line

ENGINEERING_PARENT = "ad65c8810b2e977f7261b1cd478ef6de64eef112"
MAIN = "source/main.brs"


def run(cmd, cwd=None):
    result = subprocess.run(cmd, cwd=cwd, check=True, capture_output=True,
                            text=True, timeout=45)
    if result.stderr:
        raise ValueError("Unexpected process diagnostics")
    return result.stdout


def launch_overlay(source):
    anchor = b"sub Main()\n"
    if source.count(anchor) != 1:
        raise ValueError("Unexpected launch entry-point preimage")
    patch = b"sub Main(args = invalid as Dynamic)\n    XprObserveLaunch(args)\n"
    return source.replace(anchor, patch) + b"\n" + (HERE / "launch_probe.brs").read_bytes()


def verify(brs, bsc):
    if (run([brs, "--version"]).strip(), run([bsc, "--version"]).strip()) != ("0.45.0", "0.73.9"):
        raise ValueError("Unexpected laboratory toolchain")
    receipt = json.loads(replay.blob(replay.BASE_RECEIPT, replay.PROOF))
    inventory = set(receipt["files"])
    with TemporaryDirectory(prefix="xpr-lab-signals-") as tmp:
        root = Path(tmp)
        replay.stage_base(root, inventory)
        if replay.hashes(root, inventory) != receipt["files"]:
            raise ValueError("The source profile does not match its receipt")
        paths = [*replay.OVERLAYS, *(f"build/roku-only/{name}" for name in
                 (replay.TRISTATE, replay.WINDOW_READINESS, replay.VOD_ORIGIN,
                  replay.SEGMENT_ORIGIN, replay.LIVE_STATE, replay.OPAQUE_SEGMENT))]
        for path in paths:
            replay.apply_checked(root, replay.blob(ENGINEERING_PARENT, path), inventory)
        preimages = replay.hashes(root, inventory)
        historical = NATIVE / "live_profile/observe_live.brs"
        observer = append_position_info(historical.read_bytes())
        (root / PLAYER).write_bytes(overlay((root / PLAYER).read_bytes(), observer))
        launcher = root / MAIN
        launcher.write_bytes(launch_overlay(launcher.read_bytes()))
        changed = {name: value for name, value in replay.hashes(root, inventory).items()
                   if value != preimages[name]}
        if set(changed) != {PLAYER, MAIN}:
            raise ValueError("Unexpected instrumentation delta")
        build = run([bsc, "--no-project", "--create-package=false", "--copy-to-staging=false",
                     "--deploy=false", "--diagnostic-level=warn", "--noColor"], cwd=root)
        if re.search(r"(?i)\b(?:warning|error) BS\d+", build):
            raise ValueError("Unexpected SceneGraph compiler diagnostics")

    with TemporaryDirectory(prefix="xpr-signal-oracle-") as tmp:
        root = Path(tmp)
        (root / "manifest").write_text("title=XPR signal oracle\nmajor_version=1\n")
        launch = run([brs, "-r", tmp, HERE / "launch_probe.brs", HERE / "launch_fixture.brs"])
        expected = [("home", "user_navigation"), ("external_control", "brightscript_crash"),
                    ("developer_autorun", "os_unknown"), ("unrecognized", "unrecognized"),
                    ("absent", "absent"), ("absent", "absent"), ("unrecognized", "unrecognized"),
                    ("external_control", "resource_exit"), ("external_control", "brightscript_timeout")]
        observed = []
        for line in launch.splitlines():
            row = parse_line(line)
            if not row or not line.startswith("XPR_LAB_LIFECYCLE "):
                raise ValueError("Missing launch observation")
            raw = json.loads(line.removeprefix("XPR_LAB_LIFECYCLE "))
            if set(raw) != {"launch_source", "previous_exit"}:
                raise ValueError("Unexpected raw launch keys")
            observed.append((row["launch_source"], row["previous_exit"]))
        if observed != expected:
            raise ValueError("Unexpected launch categories")

        source = root / "observer.brs"
        source.write_bytes(observer)
        render = run([brs, "-r", tmp, source, NATIVE / "live_profile/position_info_fixture.brs",
                      NATIVE.parent / "check_value.brs"])
        if (len(re.findall(r"(?m)^PASS \{", render)) != 10 or "FAIL " in render
                or render.splitlines()[-1:] != ["FAILURES= 0"]):
            raise ValueError("Unexpected render observation results")
    return {"engineering_parent": ENGINEERING_PARENT, "member_count": len(inventory),
            "launch_pass": len(expected), "render_pass": 10, "compiler": "0.73.9",
            "observer_sha256": sha256(observer).hexdigest(), "staged_changes": changed,
            "native_execution": "NOT_RUN", "packaged": False, "installed": False}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("brs", type=Path)
    cli.add_argument("bsc", type=Path)
    args = cli.parse_args()
    print(json.dumps(verify(args.brs.resolve(strict=True), args.bsc.resolve(strict=True)), indent=2))
