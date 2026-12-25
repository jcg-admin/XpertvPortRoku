"""Verifica rutas y rangos con un servidor efímero exclusivamente loopback."""
from http.client import HTTPConnection
from http.server import ThreadingHTTPServer
from threading import Thread

from serve_lan import Handler, load_assets

with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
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
    server.client = "127.0.0.2"
    assert request("GET", "/media/master.m3u8")[0] == 403
    server.shutdown()
    worker.join(timeout=3)
    print("PASS: ocho controles HTTP; sólo loopback.")
