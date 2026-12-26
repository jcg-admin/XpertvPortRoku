"""Prueba HLS/fMP4 y rangos reales, únicamente en loopback."""
import argparse
import hashlib
import http.client
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from threading import Thread



def handoff(checkout, brs, root, playlist, url):
    """Alimenta BrightScript con bytes HTTP reales; el cliente HTTP es externo."""
    sys.path.insert(0, str(checkout / "build/roku-only"))
    from build_candidate import blob, stage_future
    from check_future_overlays import BASE_RECEIPT, PROOF, hashes, stage_base
    from run_candidate_probes import ROKU, routines

    receipt = json.loads(blob("bee98e91baf69a7dcfc8f2db29858bf9ab9d5535",
                             PROOF.replace("0005/", "0006/")))
    base = json.loads(blob(BASE_RECEIPT, PROOF))
    inventory = set(receipt["files"])
    tree = root / "source-stage"
    tree.mkdir()
    stage_base(tree, inventory)
    if hashes(tree, inventory) != base["files"]:
        raise ValueError("Unexpected Roku-only 0005 staging tree")
    stage_future(tree, inventory)
    if hashes(tree, inventory) != receipt["files"]:
        raise ValueError("Unexpected Roku-only 0006 staging tree")
    proxy = (tree / "components/Tasks/68d2f.brs").read_bytes()
    proxy, count = re.subn(rb"(?ms)^function FetchManifest\([^\n]*\n.*?^end function\r?\n", b"", proxy)
    assert count == 1
    player = routines((tree / "components/5ac93.brs").read_bytes(), "OnProxyError")
    fixture = (checkout / "build/roku-only/hls/media_layout_fixture.brs").read_bytes().split(b"sub Main()", 1)[0]
    lines = b" + Chr(10) + ".join(b'"' + line.replace(b'"',b'""') + b'"'
                                 for line in playlist.splitlines())
    code = (b'''
sub Main()
    prepare_case()
    m.alternate = "''' + url.encode("ascii")
            + b'''"
    m.candUrls[1] = m.alternate
    m.body = ''' + lines + b' + Chr(10)')
    code += b"""
    result = AccumulateAndBuild()
    if result <> "" or m.top.error <> "media_layout_hls_directo" or m.nextIdx <> 0 then return
    current = {GetRoSGNode:event_node,GetData:event_data,node:m.top,reason:m.top.error}
    OnProxyError(current)
    OnProxyError(current)
    if m.plays.Count() <> 1 or m.plays[0].hint <> "alternate" then return
    print m.plays[0].url
end sub
"""
    root = root / "brs-probe"
    root.mkdir()
    (root / "manifest").write_text("title=Offline fMP4 handoff\nmajor_version=1\n")
    program = root / "probe.brs"
    program.write_bytes(b"\n".join((
        proxy, player, (tree / "source/b540f.brs").read_bytes(),
        routines((ROKU / "manifest_window.brs").read_bytes(), "reset_window"), fixture,
        (ROKU / "check_value.brs").read_bytes(), code,
    )))
    result = subprocess.run([str(brs), "-r", str(root), str(program)], capture_output=True,
                            text=True, check=True, timeout=25)
    if result.stderr or result.stdout.splitlines() != [url]:
        raise ValueError((result.stdout, result.stderr))
    return result.stdout.strip()

def main():
    if not __debug__:
        raise RuntimeError("Run without Python optimization to preserve test assertions")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--checkout", type=Path, required=True)
    parser.add_argument("--brs", type=Path, required=True)
    args = parser.parse_args()
    with TemporaryDirectory(prefix="xpr-fmp4-") as temp:
        root = Path(temp)
        subprocess.run([
            "ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi",
            "-i", "testsrc2=size=160x90:rate=24", "-t", "4", "-an",
            "-c:v", "libx264", "-threads", "1", "-g", "24", "-sc_threshold", "0",
            "-f", "hls", "-hls_time", "1", "-hls_playlist_type", "vod",
            "-hls_segment_type", "fmp4", "-hls_flags", "single_file", "stream.m3u8",
        ], cwd=root, check=True, timeout=30)
        playlist = (root / "stream.m3u8").read_bytes()
        media = (root / "stream.m4s").read_bytes()
        spans = [(int(offset), int(size)) for size, offset in
                 re.findall(rb"(\d+)@(\d+)", playlist)]
        if len(spans) != 5 or b"#EXT-X-MAP" not in playlist:
            raise ValueError("Expected init and four fragment ranges")
        logs = []

        class Origin(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_GET(self):
                data = b""
                headers = {}
                if self.path == "/stream.m3u8":
                    code, data = 200, playlist
                elif self.path == "/stream.m4s":
                    match = re.fullmatch(r"bytes=(\d+)-(\d+)", self.headers.get("Range", ""))
                    if not match:
                        code, data = 200, media
                    else:
                        start, end = map(int, match.groups())
                        if start <= end < len(media):
                            code, data = 206, media[start:end + 1]
                            headers["Content-Range"] = f"bytes {start}-{end}/{len(media)}"
                        else:
                            code = 416
                            headers["Content-Range"] = f"bytes */{len(media)}"
                else:
                    code = 404
                self.send_response(code)
                for key, value in headers.items():
                    self.send_header(key, value)
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
                logs.append((self.path, code))

        with ThreadingHTTPServer(("127.0.0.1", 0), Origin) as server:
            thread = Thread(target=server.serve_forever, daemon=True)
            thread.start()
            try:
                def fetch(path, interval=None):
                    headers = {} if interval is None else {"Range": interval}
                    conn = http.client.HTTPConnection("127.0.0.1", server.server_port, timeout=3)
                    try:
                        conn.request("GET", path, headers=headers)
                        response = conn.getresponse()
                        return response.status, response.getheader("Content-Range"), response.read()
                    finally:
                        conn.close()

                observed = fetch("/stream.m3u8")
                assert observed == (200, None, playlist)
                delegated = handoff(args.checkout.resolve(), args.brs.resolve(), root, observed[2],
                                    f"http://127.0.0.1:{server.server_port}/stream.m3u8")
                assert fetch("/" + delegated.rsplit("/", 1)[1]) == observed
                assert fetch("/stream.m4s") == (200, None, media)
                fragments = []
                for start, length in spans:
                    end = start + length - 1
                    expected = media[start:end + 1]
                    assert fetch("/stream.m4s", f"bytes={start}-{end}") == (
                        206, f"bytes {start}-{end}/{len(media)}", expected)
                    fragments.append(expected)
                assert fragments[0][4:8] == b"ftyp" and b"moov" in fragments[0]
                assert all(b"moof" in part and b"mdat" in part for part in fragments[1:])
                assert b"".join(fragments) == media
                for invalid in (f"bytes={len(media)}-{len(media)+2}", "bytes=10-9"):
                    assert fetch("/stream.m4s", invalid) == (416, f"bytes */{len(media)}", b"")
                assert fetch("/missing.m4s") == (404, None, b"")
                decoded = root / "readback.mp4"
                decoded.write_bytes(b"".join(fragments))
                subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i",
                                str(decoded), "-map", "0:v:0", "-f", "null", "-"],
                               check=True, timeout=30)
            finally:
                server.shutdown()
                thread.join(3)
        print(json.dumps({"checks": "PASS", "http_requests": logs, "ranges": spans,
                          "media_sha256": hashlib.sha256(media).hexdigest(),
                          "decode": "PASS", "productive_delegation": "PASS", "device": "NOT_RUN"}, indent=2))


if __name__ == "__main__":
    main()
