"""Contrasta Live y VOD con la misma playlist maestra sintética sin red."""

import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from run_candidate_probes import ROKU, routines
from run_master_handoff_probe import load, load_named_task
from run_variants import proxy_routines


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="ZIP custodiado o directorio de perfil")
    parser.add_argument("brs", type=Path)
    args = parser.parse_args()
    player = routines(load(args.source, "components/5ac93.brs"), "OnProxyError",
                      "OnVodHostPicked", "LaunchVodStream", "VodVariantAudioTokens",
                      "AudioTokenPenalty", "VodAudioPenalty")
    proxy = proxy_routines(load_named_task(
        args.source, "components/Tasks/manifest_proxy.brs", "components/Tasks/68d2f.brs"
    ))
    selection = routines(load_named_task(
        args.source, "components/Tasks/vod_probe_task.brs", "components/Tasks/7be14.brs"
    ), "ProbeCompatibleHls")
    parser_source = load(args.source, "source/b540f.brs")
    safe_text = routines(load(args.source, "source/d29a3.brs"), "SafeStr")
    with tempfile.TemporaryDirectory(prefix="xpr-live-vod-hls-") as tmp:
        stage = Path(tmp)
        (stage / "manifest").write_text("title=Comparative Live and VOD HLS\nmajor_version=1\n")
        program = stage / "probe.brs"
        program.write_bytes(b"\n".join((player, proxy, selection, parser_source, safe_text,
                                        (HERE / "live_vod_fixture.brs").read_bytes(),
                                        (ROKU / "check_value.brs").read_bytes())))
        result = subprocess.run([str(args.brs.resolve(strict=True)), "-r", tmp, str(program)],
                                text=True, capture_output=True, check=False, timeout=20)
    print(result.stdout, end="")
    checks = re.findall(r"(?m)^(PASS|FAIL) \{", result.stdout)
    if result.returncode or result.stderr or checks != ["PASS"] * 15:
        raise SystemExit(f"Unexpected Live/VOD HLS outcomes: {checks}; {result.stderr}")
    print("SUMMARY live_vod_hls 15 PASS 0 FAIL")


if __name__ == "__main__":
    main()
