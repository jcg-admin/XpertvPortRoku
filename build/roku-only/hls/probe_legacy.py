"""Reproduce la clasificación singular sobre la rutina original del ZIP."""
import argparse
from pathlib import Path
import subprocess
import tempfile
from zipfile import ZipFile
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from run_candidate_probes import routines


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument("brs", type=Path)
    args = cli.parse_args()
    with ZipFile(args.archive) as archive:
        exact = routines(archive.read("components/Tasks/CodecProbeTask.brs"), "ProbeHlsManifest")
    boundary = b'    if type(msg) <> "roUrlEvent" or msg.GetResponseCode() < 200 or msg.GetResponseCode() >= 300 then return ""'
    assert exact.count(boundary) == 1
    # Sólo sustituye el evento nativo; el cuerpo clasificador es exacto.
    old = exact[exact.index(boundary) + len(boundary):]
    code = b'function legacy(bodyText as String) as String\n' + old.replace(
        b'LCase(SafeStr(msg.GetString()))', b'LCase(bodyText)') + b'''
sub Main()
    q = Chr(34)
    lf = Chr(10)
    mixed = "#EXTM3U"+lf+"#EXT-X-STREAM-INF:BANDWIDTH=4000000,CODECS="+q+"hvc1.1.6"+q+lf+"hevc.m3u8"+lf+"#EXT-X-STREAM-INF:BANDWIDTH=2000000,CODECS="+q+"avc1.640028,mp4a.40.2"+q+lf+"avc.m3u8"+lf
    misleading = "#EXTM3U"+lf+"# avc1 al margen"+lf+"#EXT-X-STREAM-INF:BANDWIDTH=4000000,CODECS="+q+"hvc1.1.6"+q+lf+"avc1-name.m3u8"+lf
    print legacy(mixed)
    print legacy(misleading)
end sub
'''
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "manifest").write_text("title=HLS Probe RED\nmajor_version=1\n")
        fn = root / "probe.brs"
        fn.write_bytes(code)
        result = subprocess.run([str(args.brs.resolve()), "-r", tmp, str(fn)], check=True,
                                text=True, capture_output=True, timeout=20)
    assert not result.stderr and result.stdout.splitlines() == ["H.264/AVC", "H.264/AVC"]
    print("RED mixed: returned H.264/AVC; expected multiple video codecs")
    print("RED misleading comment and URI: returned H.264/AVC; expected H.265/HEVC")


if __name__ == "__main__":
    main()
