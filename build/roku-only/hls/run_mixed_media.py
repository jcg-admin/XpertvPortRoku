"""Verifica master AVC/HEVC real con AAC silencioso y selección Roku 0006."""
import argparse
from functools import partial
import hashlib
from http.client import HTTPConnection
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from threading import Thread
from urllib.parse import urlsplit


def run(args):
    sys.path.insert(0, str(args.checkout / "build/roku-only"))
    from build_candidate import stage_future
    from check_future_overlays import BASE_RECEIPT, PROOF, blob, hashes, stage_base
    from run_candidate_probes import routines

    with TemporaryDirectory(prefix="xpr-mixed-av-") as temp:
        work = Path(temp)
        sources = work / "source-stage"
        sources.mkdir()
        reference = json.loads(blob(BASE_RECEIPT, PROOF))["files"]
        stage_base(sources, set(reference))
        assert hashes(sources, reference) == reference
        stage_future(sources, set(reference))
        runtime = sources / "source/b540f.brs"
        registered = json.loads(blob("bee98e91baf69a7dcfc8f2db29858bf9ab9d5535", ".agents/workspace/product-characterization/runs/coord-roku-only-0006/build-proof.json"))
        assert hashes(sources, reference) == registered["files"]
        selector = routines(runtime.read_bytes(), "HlsAttributes", "HlsVideoCodec", "HlsParseVariants",
                            "HlsCodecSupported", "HlsVariantUrl", "HlsSelectVariant")

        origin = work / "origin"
        origin.mkdir()
        for name, encoder in (("avc", "libx264"), ("hevc", "libx265")):
            folder = origin / name
            folder.mkdir()
            configure = ["-x265-params", "pools=none:frame-threads=1:log-level=error:scenecut=0"] if name == "hevc" else ["-sc_threshold", "0"]
            subprocess.run([
                "ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i",
                "testsrc2=size=160x90:rate=24", "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo",
                "-t", "2", "-c:v", encoder, "-threads", "1", "-g", "24", *configure,
                "-c:a", "aac", "-f", "hls", "-hls_time", "1", "-hls_playlist_type", "vod",
                "-hls_segment_filename", "seg%02d.ts", "index.m3u8",
            ], cwd=folder, check=True, timeout=30)
        header = "#EXTM3U\n"
        hevc = '#EXT-X-STREAM-INF:BANDWIDTH=900000,RESOLUTION=160x90,CODECS="hev1.1.6.L30.B0,mp4a.40.2"\nhevc/index.m3u8\n'
        avc = '#EXT-X-STREAM-INF:BANDWIDTH=600000,RESOLUTION=160x90,CODECS="avc1.64000b,mp4a.40.2"\navc/index.m3u8\n'
        (origin / "mixed.m3u8").write_text(header + hevc + avc, encoding="ascii")
        (origin / "unsupported.m3u8").write_text(header + hevc, encoding="ascii")
        requested = []

        class Handler(SimpleHTTPRequestHandler):
            def log_message(self, *unused):
                pass

            def do_GET(self):
                requested.append(self.path)
                super().do_GET()

        with ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=origin)) as server:
            thread = Thread(target=server.serve_forever, daemon=True)
            thread.start()
            try:
                address = f"http://127.0.0.1:{server.server_port}"

                def fetch(path):
                    conn = HTTPConnection("127.0.0.1", server.server_port, timeout=5)
                    try:
                        conn.request("GET", path)
                        reply = conn.getresponse()
                        assert reply.status == 200
                        return reply.read()
                    finally:
                        conn.close()

                def select(path):
                    master = fetch(path)
                    lines = b" + Chr(10) + ".join(
                        b'"' + line.replace(b'"', b'""') + b'"' for line in master.splitlines())
                    probe_root = work / path.strip("/").replace(".", "_")
                    probe_root.mkdir()
                    (probe_root / "manifest").write_text("title=Local HLS probe\nmajor_version=1\n")
                    probe = probe_root / "select.brs"
                    probe.write_bytes(selector + b'\nsub Main()\n result = HlsSelectVariant(' +
                                      lines + b' + Chr(10), "' + (address + path).encode("ascii") +
                                      b'", {avc:true,hevc:false}, 720)\n print FormatJson(result)\nend sub\n')
                    result = subprocess.run([str(args.brs), "-r", str(probe_root), str(probe)],
                                            capture_output=True, text=True, check=True, timeout=20)
                    assert not result.stderr
                    return json.loads(result.stdout)

                selected = select("/mixed.m3u8")
                assert selected["status"] == "selected"
                assert selected["url"] == address + "/avc/index.m3u8"
                child_path = urlsplit(selected["url"]).path
                child = fetch(child_path)
                names = [name for name in child.decode("ascii").splitlines() if not name.startswith("#")]
                assert names == ["seg00.ts", "seg01.ts"]
                data = b"".join(fetch("/avc/" + name) for name in names)
                assert data == b"".join((origin / "avc" / name).read_bytes() for name in names)
                received = work / "selected.ts"
                received.write_bytes(data)
                for media, video in ((received, "h264"), (origin / "hevc" / "seg00.ts", "hevc")):
                    codecs = subprocess.check_output(
                        ["ffprobe", "-v", "error", "-show_entries", "stream=codec_name", "-of", "json", str(media)],
                        text=True, timeout=15)
                    assert {r["codec_name"] for r in json.loads(codecs)["streams"]} == {video, "aac"}
                    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(media),
                                    "-f", "null", "-"], check=True, timeout=20)
                negative = select("/unsupported.m3u8")
                assert negative["status"] == "incompatible"
                assert requested == ["/mixed.m3u8", "/avc/index.m3u8", "/avc/seg00.ts",
                                     "/avc/seg01.ts", "/unsupported.m3u8"]
            finally:
                server.shutdown()
                thread.join(3)
        return {"requests": requested, "selected_bytes": len(data), "selection": "AVC/AAC",
                "selected_sha256": hashlib.sha256(data).hexdigest(),
                "negative": negative["status"], "decode": "PASS", "roku_device": "NOT_RUN"}


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without Python optimization to preserve test assertions")
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--checkout", type=lambda p: Path(p).resolve(), required=True)
    cli.add_argument("--brs", type=lambda p: Path(p).resolve(), required=True)
    print(json.dumps(run(cli.parse_args()), indent=2))
