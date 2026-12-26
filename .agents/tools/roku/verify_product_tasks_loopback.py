"""Pruebas HTTP sólo loopback y parser/PTS reales con slices de fixture."""
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from threading import Thread
from http.client import HTTPConnection
from http.server import ThreadingHTTPServer

root = Path(__file__).resolve().parents[3] / "tests" / "roku" / "product_tasks_lan"
spec = importlib.util.spec_from_file_location("product_tasks_lab", root / "lab.py")
lab = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lab)
_, assets = lab.verified_bundle()
raw = assets["/media/duration.ts"][0]
with ThreadingHTTPServer(("127.0.0.1", 0), lab.Handler) as server:
    server.client = "127.0.0.1"
    server.assets = assets
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()

    def get(path, range_=None):
        connection = HTTPConnection("127.0.0.1", server.server_port, timeout=4)
        connection.request("GET", path, headers={"Range": range_} if range_ else {})
        response = connection.getresponse()
        out = response.status, dict(response.getheaders()), response.read()
        connection.close()
        return out

    try:
        c, head, first = get("/media/duration.ts", "bytes=0-65535")
        assert c == 206 and first == raw[:65536]
        c, tail, last = get("/media/duration.ts", f"bytes={len(raw)-131072}-{len(raw)-1}")
        assert c == 206 and last == raw[-131072:] and head["ETag"] == tail["ETag"]
        assert get("/media/duration.ts", f"bytes={len(raw)}-")[0] == 416
        c, _, subtitles = get("/media/synthetic.srt")
        assert c == 200 and subtitles == assets["/media/synthetic.srt"][0]
        assert get("/channel/manifest")[0] == 404
    finally:
        server.shutdown()
        thread.join(timeout=3)

duration = (root / "channel/components/Tasks/VodDurTask.brs").read_text()
parse = (root / "channel/components/Tasks/8f036.brs").read_text()
program = duration[duration.index("function VodRangeTotal"):]+parse[parse.index("function ParseSrt"):]
srt = " + Chr(10) + ".join(json.dumps(line) for line in subtitles.decode().splitlines())
program += f"""
sub Main()
    firstBytes = {json.dumps(list(first))}
    lastBytes = {json.dumps(list(last))}
    first = ExtractPtsFromTs(firstBytes, true, -1)
    if first = invalid then return
    last = ExtractPtsFromTs(lastBytes, false, first.pid)
    if last = invalid then return
    print VodPtsSeconds(first.pts, last.pts)
    print FormatJson(ParseSrt({srt}))
    print VodRangeTotal(206, "bytes 0-65535/{len(raw)}", 0&, 65535&, 65536).ToStr()
end sub
"""
with tempfile.TemporaryDirectory(prefix="xpr-local-media-") as tmp:
    path = Path(tmp)
    (path / "head.ts").write_bytes(first)
    (path / "tail.ts").write_bytes(last)
    (path / "fixture.srt").write_bytes(subtitles)
    (path / "fixture.brs").write_text(program)
    result = subprocess.run([str(Path(sys.argv[1]).resolve()), "--root", tmp, str(path / "fixture.brs")],
                            cwd=tmp, capture_output=True, text=True, timeout=60, check=True)
    duration_out, cues, total = result.stdout.splitlines()
    assert 70 <= int(duration_out.strip()) <= 72 and int(total) == len(raw)
    observed = json.loads(cues)
    assert observed == [{"s": .5, "e": 2.5, "t": "LAB UNO"},
                        {"s": 3, "e": 5.5, "t": "LAB DOS"}], observed
print(json.dumps({"loopback_http_pass": 5, "production_helper_duration_seconds": int(duration_out),
                  "production_helper_srt_cues": observed, "native_scenegraph": "NOT_RUN",
                  "product_startup": "NOT_RUN",
                  "brs": subprocess.check_output([sys.argv[1], "--version"], text=True).strip(),
                  "node": subprocess.check_output(["node", "--version"], text=True).strip()}, indent=2))
