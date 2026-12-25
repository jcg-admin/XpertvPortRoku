"""Verifica rutas y rangos con un servidor efímero exclusivamente loopback."""
from http.client import HTTPConnection
from http.server import ThreadingHTTPServer
from threading import Thread
import json

from serve_lan import Handler, load_assets

with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
    trace = []
    server.telemetry = lambda line: trace.append(json.loads(line))
    server.client = "127.0.0.1"
    server.assets = load_assets()
    worker = Thread(target=server.serve_forever, daemon=True)
    worker.start()

    def request(method, path, headers=None):
        conn = HTTPConnection("127.0.0.1", server.server_port, timeout=3)
        conn.request(method, path, headers=headers or {})
        response = conn.getresponse()
        result = response.status, dict(response.getheaders()), response.read()
        conn.close()
        return result

    assert request("GET", "/media/master.m3u8")[0] == 200
    status, meta, body = request("HEAD", "/media/av.ts")
    assert status == 200 and not body and meta["Accept-Ranges"] == "bytes"
    status, meta, body = request("GET", "/media/av.ts", {"Range": "bytes=0-187"})
    assert status == 206 and len(body) == 188 and body[0] == 0x47
    assert meta["Content-Range"].startswith("bytes 0-187/")
    assert request("GET", "/media/av.ts", {"Range": "bytes=10000000-"})[0] == 416
    assert request("GET", "/media/av.ts", {"Range": "bytes=0-1,3-4"})[0] == 416
    assert request("GET", "/")[0] == 404
    assert request("GET", "/media/../serve_lan.py")[0] == 404
    paired_gets = 0
    for kind in ("followup-video", "followup-av"):
        prefix = "/media/" + kind + "/"
        status, _, playlist = request("GET", prefix + "index.m3u8")
        assert status == 200
        paired_gets += 1
        names = [line for line in playlist.decode().splitlines() if line and not line.startswith("#")]
        assert names == [f"seg{i:02d}.ts" for i in range(4)]
        for name in names:
            status, _, body = request("GET", prefix + name)
            assert status == 200 and body == server.assets[prefix + name][0]
            paired_gets += 1
    assert paired_gets == 10
    server.client = "127.0.0.2"
    assert request("GET", "/media/master.m3u8")[0] == 403
    assert len(trace) == 15
    assert all(set(r) == {"utc_ms", "elapsed_ms", "method", "asset", "status",
                          "bytes_written", "range"} for r in trace)
    assert any(r["status"] == 206 and r["range"] == [0, 187]
               and r["bytes_written"] == 188 for r in trace)
    assert all("127." not in json.dumps(r) for r in trace)
    server.shutdown()
    worker.join(timeout=3)
    print("PASS: dieciocho controles HTTP; sólo loopback.")
