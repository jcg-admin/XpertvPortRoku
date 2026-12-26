"""Ensaya overlays sobre el perfil fuente 0005, sin construir un ZIP."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import tempfile

from build_candidate import (
    CATALOG_RECOVERY, CHANNEL, CONSOLIDATED_IDENTITY, HLS_PROFILE, LIVE_CONSOLIDATION,
    admitted, blob, git, sha, validate,
)

BASE = "43fa86a169fc6efc3cb42c77629d9429129bea0d"
BASE_RECEIPT = "89f72f5bf65d76cf77471db64ee1303d09791e8e"
OVERLAY_REVISION = "c190c8a8ba8052043aed61eee5cc7b95e24eeb40"
PROOF = ".agents/workspace/product-characterization/runs/coord-roku-only-0005/build-proof.json"
OVERLAYS = (
    "build/roku-only/future-video-failover-overlay.patch",
    "build/roku-only/future-vod-codec-overlay.patch",
)
HERE = Path(__file__).resolve().parent
TRISTATE = "future-vod-tristate-overlay.patch"
TRISTATE_PROBE = "run_vod_tristate_probe.py"
WINDOW_READINESS = "future-live-window-readiness-overlay.patch"
WINDOW_PROBE = "run_live_window_readiness_probe.py"
VOD_ORIGIN = "future-vod-origin-response-overlay.patch"
VOD_ORIGIN_PROBE = "hls/run_vod_origin_response.py"
SEGMENT_ORIGIN = "future-live-segment-origin-overlay.patch"
OPAQUE_SEGMENT = "future-live-opaque-segment-overlay.patch"
SEGMENT_PROBE = "hls/run_segment_origin.py"
LIVE_STATE = "future-live-state-overlay.patch"
LIVE_STATE_PROBE = "run_live_state_probe.py"
MEDIA_LAYOUT = "future-live-media-layout-overlay.patch"
MEDIA_LAYOUT_PROBE = "hls/run_media_layout.py"
SUBTITLE_TIME = "future-subtitle-time-overlay.patch"
SUBTITLE_TIME_PROBE = "run_subtitle_time_probe.py"
CHANNEL_LIST = "future-channel-list-overlay.patch"
CHANNEL_LIST_PROBE = "run_channel_list_probe.py"
INDEX = re.compile(
    rb"(?m)^diff --git a/([^\n]+) b/([^\n]+)\nindex ([0-9a-f]{7,40})\.\.([0-9a-f]{7,40}) 100644$"
)


def hashes(stage, inventory):
    return {name: sha((stage / name).read_bytes()) for name in sorted(inventory)}


def apply_checked(stage, data, inventory):
    """Exige identidades Git de entrada y salida de cada miembro modificado."""
    headers = INDEX.findall(data)
    if not headers or len(headers) != data.count(b"diff --git "):
        raise ValueError("Unsupported patch structure")
    rows = {}
    for old_name, new_name, before, after in headers:
        name = old_name.decode()
        if old_name != new_name or name not in inventory or name in rows:
            raise ValueError("Unexpected patch member")
        actual = git("hash-object", str(stage / name), cwd=stage).strip().decode()
        if not actual.startswith(before.decode()):
            raise ValueError(f"Patch preimage mismatch: {name}")
        rows[name] = {"before": actual, "expected_prefix": after.decode()}
    subprocess.run(["git", "apply", "--unidiff-zero", "--whitespace=error", "-"],
                   cwd=stage, input=data, check=True, timeout=10)
    for name, row in rows.items():
        actual = git("hash-object", str(stage / name), cwd=stage).strip().decode()
        if not actual.startswith(row.pop("expected_prefix")):
            raise ValueError(f"Patch postimage mismatch: {name}")
        row["after"] = actual
    return rows


def stage_base(stage, inventory):
    """Reconstruye el perfil sólo desde objetos Git y coteja todos sus blobs."""
    for name in sorted(inventory):
        if not admitted(name):
            raise ValueError("Invalid base member")
        path = stage / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(blob(BASE, f"{CHANNEL}/{name}"))
    for path in (HLS_PROFILE, CATALOG_RECOVERY, *LIVE_CONSOLIDATION, CONSOLIDATED_IDENTITY):
        apply_checked(stage, blob(BASE, path), inventory)


def run_probe(program, stage, brs, expected):
    result = subprocess.run(
        ["python3", "-B", str(HERE / program), str(stage), str(brs), "--expected", expected],
        capture_output=True, text=True, check=True, timeout=30,
    )
    if result.stderr:
        raise ValueError("Unexpected probe diagnostics")
    return result.stdout.splitlines()[-1]


def check(brs, bsc):
    """Demuestra orden, mutación esperada, compilación y pruebas RED/GREEN."""
    proof = json.loads(blob(BASE_RECEIPT, PROOF))
    if proof["source_revision"] != BASE or len(proof["files"]) != 69:
        raise ValueError("Unexpected base receipt")
    inventory = set(proof["files"])
    version = lambda path: subprocess.check_output([str(path), "--version"], text=True).strip()
    if (version(brs), version(bsc)) != ("0.45.0", "0.73.9"):
        raise ValueError("Unexpected toolchain")
    with tempfile.TemporaryDirectory(prefix="xpr-future-source-") as tmp:
        stage = Path(tmp)
        stage_base(stage, inventory)
        if hashes(stage, inventory) != proof["files"]:
            raise ValueError("The staged tree does not match 0005 receipt")
        probes = ("run_video_failover_probe.py", "run_vod_codec_probe.py")
        red = [run_probe(program, stage, brs, "red") for program in (*probes, WINDOW_PROBE, VOD_ORIGIN_PROBE)]
        patches = [blob(OVERLAY_REVISION, path) for path in OVERLAYS]
        try:
            apply_checked(stage, patches[1], inventory)
        except ValueError as error:
            if str(error) != "Patch preimage mismatch: components/5ac93.brs":
                raise
        else:
            raise ValueError("Reversed order was not rejected")
        if hashes(stage, inventory) != proof["files"]:
            raise ValueError("Rejected order mutated the staged tree")
        applied = [apply_checked(stage, data, inventory) for data in patches]
        red.append(run_probe(TRISTATE_PROBE, stage, brs, "red"))
        applied.append(apply_checked(stage, (HERE / TRISTATE).read_bytes(), inventory))
        applied.append(apply_checked(stage, (HERE / WINDOW_READINESS).read_bytes(), inventory))
        applied.append(apply_checked(stage, (HERE / VOD_ORIGIN).read_bytes(), inventory))
        red.extend(run_probe(program, stage, brs, "red") for program in
                   (SEGMENT_PROBE, LIVE_STATE_PROBE))
        for patch in (SEGMENT_ORIGIN, LIVE_STATE):
            applied.append(apply_checked(stage, (HERE / patch).read_bytes(), inventory))
        red.append(run_probe(SEGMENT_PROBE, stage, brs, "uri_only"))
        applied.append(apply_checked(stage, (HERE / OPAQUE_SEGMENT).read_bytes(), inventory))
        red.append(run_probe(MEDIA_LAYOUT_PROBE, stage, brs, "red"))
        applied.append(apply_checked(stage, (HERE / MEDIA_LAYOUT).read_bytes(), inventory))
        red.append(run_probe(SUBTITLE_TIME_PROBE, stage, brs, "red"))
        applied.append(apply_checked(stage, (HERE / SUBTITLE_TIME).read_bytes(), inventory))
        red.append(run_probe(CHANNEL_LIST_PROBE, stage, brs, "red"))
        applied.append(apply_checked(stage, (HERE / CHANNEL_LIST).read_bytes(), inventory))
        prospective = hashes(stage, inventory)
        changed = {p for p in inventory if prospective[p] != proof["files"][p]}
        if changed != {"components/17c82.brs", "components/5ac93.brs", "components/Tasks/68d2f.brs",
                       "components/Tasks/7be14.brs", "source/b540f.brs"}:
            raise ValueError("Unexpected future source delta")
        validate(stage, inventory)
        build = subprocess.run(
            [str(bsc), "--no-project", "--create-package=false", "--copy-to-staging=false",
             "--deploy=false", "--diagnostic-level=warn", "--noColor"], cwd=stage,
            capture_output=True, text=True, check=True, timeout=45)
        if build.stderr or re.search(r"\b(?:warning|error) BS\d+", build.stdout, re.I):
            raise ValueError("Future source compiler diagnostics")
        green = [run_probe(program, stage, brs, "green") for program in
                 (*probes, WINDOW_PROBE, TRISTATE_PROBE, VOD_ORIGIN_PROBE,
                  SEGMENT_PROBE, LIVE_STATE_PROBE, MEDIA_LAYOUT_PROBE, SUBTITLE_TIME_PROBE, CHANNEL_LIST_PROBE)]
        comparison = subprocess.run(
            ["python3", "-B", str(HERE / "hls" / "run_live_vod.py"), str(stage), str(brs)],
            capture_output=True, text=True, check=True, timeout=30,
        )
        if comparison.stderr:
            raise ValueError("Unexpected Live/VOD comparison diagnostics")
        hls = subprocess.run(
            ["python3", "-B", str(HERE / "hls" / "run_variants.py"), str(stage), str(brs)],
            capture_output=True, text=True, check=True, timeout=45,
        )
        if hls.stderr:
            raise ValueError("Unexpected HLS regression diagnostics")
    return {"base": BASE, "receipt": BASE_RECEIPT, "overlay_revision": OVERLAY_REVISION,
            "members": len(inventory), "reverse_rejected": True,
            "ordered_git_blobs": applied, "future_player_sha256": prospective["components/5ac93.brs"],
            "future_proxy_sha256": prospective["components/Tasks/68d2f.brs"],
            "red": red, "green": green,
            "live_vod_hls": comparison.stdout.splitlines()[-1],
            "hls_regression": hls.stdout.splitlines()[-1],
            "future_changed_members": sorted(changed),
            "zip_generated": False, "native_execution": "NOT_RUN"}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("brs", type=Path)
    cli.add_argument("bsc", type=Path)
    options = cli.parse_args()
    print(json.dumps(check(options.brs.resolve(strict=True), options.bsc.resolve(strict=True)), indent=2))
