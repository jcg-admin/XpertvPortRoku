"""Verifica los entornos, sin ejecutar artefactos históricos ni acceder a sus destinos."""
from importlib import metadata
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import tomllib
import zipfile

import m3u8
import networkx as nx
import psutil

ROOT = Path(__file__).resolve().parents[2]
LOCKS = ROOT / "build/toolchain"
sys.path.insert(0, str(ROOT / "research"))
import decompile


def require(ok, message):
    if not ok:
        raise ValueError(message)


def wheels():
    env = Path(os.environ["UV_PROJECT_ENVIRONMENT"]).resolve()
    require(Path(sys.prefix).resolve() == env != Path(sys.base_prefix), "Entorno externo")
    packages = tomllib.loads((ROOT / "uv.lock").read_text())["package"]
    locked = {p["name"]: p for p in packages if "registry" in p["source"]}
    for name, package in locked.items():
        dist = metadata.distribution(name)
        require(dist.version == package["version"] and
                Path(dist.locate_file("")).resolve().is_relative_to(env), name)
    for line in (LOCKS / "analysis.lock").read_text().splitlines():
        pin, digest = line.split(" --hash=")
        name, version = pin.split("==")
        package = locked[name]
        require(package["version"] == version and
                digest in {w["hash"] for w in package["wheels"]}, pin)
    for line in (LOCKS / "support.sha256").read_text().splitlines():
        digest, file = line.split()
        if file.endswith(".whl"):
            package = locked[file.split("-")[0]]
            require(any(w["url"].endswith("/" + file) and w["hash"] == "sha256:" + digest
                        for w in package["wheels"]), file)
    print("PyPI", len(locked), "distribuciones locales, 5 huellas históricas")


def ilspy():
    os.umask(0o077)
    private = decompile.PRIVATE
    private.mkdir(exist_ok=True)
    require(not private.is_symlink(), "Custodia inválida")
    package = private / decompile.PACKAGE
    if not package.exists():
        url = f"https://api.nuget.org/v3-flatcontainer/ilspycmd/{decompile.VERSION}/{package.name}"
        with tempfile.NamedTemporaryFile(dir=private) as part:
            subprocess.run(["curl", "--proto", "=https", "--retry", "3", "-fsSL",
                            url, "-o", part.name], check=True)
            require(decompile.sha(Path(part.name)) == decompile.HASH, package.name)
            try:
                os.link(part.name, package)
            except FileExistsError:
                pass
    require(decompile.sha(package) == decompile.HASH, package.name)
    with tempfile.TemporaryDirectory(dir=decompile.PRIVATE) as work:
        with zipfile.ZipFile(package) as archive:
            archive.extractall(work)
        cli = Path(work) / "tools/net8.0/any/ilspycmd.dll"
        subprocess.run(["dotnet", cli, "--disable-updatecheck", "--version"],
                       check=True, timeout=30)


def diagnostics():
    report = json.loads((ROOT / "research/runs/managed.json").read_text())
    for key, body in sorted(report["historical"].items()):
        methods = body["methods"]
        graph = nx.DiGraph()
        graph.add_nodes_from(methods)
        graph.add_edges_from((name, target) for name, method in methods.items()
                             for op, target, _ in method.get("calls", [])
                             if target in methods and op in ("call", "callvirt", "newobj"))
        reachable = nx.descendants(graph, body["clr"]["entry"])
        require(reachable, key)
        print(key, "métodos", len(graph), "arcos internos", graph.size(),
              "descendientes directos o transitivos de entrada", len(reachable))
    playlist = m3u8.loads("#EXTM3U\n#EXT-X-MEDIA-SEQUENCE:17\n#EXTINF:2,\na.ts\n"
                           "#EXT-X-DISCONTINUITY\n#EXTINF:3,\nb.ts\n#EXT-X-ENDLIST\n")
    require([(s.media_sequence, s.duration, s.discontinuity) for s in playlist.segments]
            == [(17, 2, False), (18, 3, True)], "HLS")
    with socket.socket() as local:
        local.bind(("127.0.0.1", 0))
        local.listen()
        require(any(c.fd == local.fileno() and c.laddr == local.getsockname()
                    and c.status == psutil.CONN_LISTEN
                    for c in psutil.Process().net_connections(kind="tcp4")), "TCP local")
    print("HLS secuencias 17 y 18, discontinuidad y escucha TCP propia verificadas")


if __name__ == "__main__":
    wheels()
    diagnostics()
    ilspy()
