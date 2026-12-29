"""Correlaciona bytes de Desktop con BridgeTask y VideoPlayer sin red."""

import argparse
import hashlib
import json
import re
import shutil
import subprocess
from pathlib import Path

from project_management_source_paths import worktree_roots
from roku.source_locator import BRIDGE_XML, current

ROOT = Path(__file__).resolve().parents[2]
TESTS = ROOT / "tests/roku"


def replay_channel(root, staged):
    """Exige una sola raíz de paquete; no mezcla anfitrión y biblioteca físicos."""
    if staged is None:
        roots = worktree_roots(root)
        if len(roots) != 1:
            raise ValueError("Supply --source with the explicit staged Roku source")
        staged = root / roots[0]
    if not all((staged / name).is_dir() for name in ("source", "components")) \
            or not (staged / "manifest").is_file():
        raise ValueError("Expected one complete channel source")
    return staged


def bridge_scripts(channel):
    """El XML conserva sus rutas pkg exactas, sin reparar declaraciones rotas."""
    source = current(channel, BRIDGE_XML)
    scripts = re.findall(r'uri="pkg:/([^"]+\.brs)"', source.read_text(encoding="utf-8"))
    if not scripts:
        raise ValueError("No BridgeTask declarations")
    return tuple(channel / name for name in scripts)


def http_frame(data):
    """Extrae una respuesta completa y rechaza un cuerpo no entregado."""
    if not data:
        raise ValueError("No emitted response")
    head, separator, body = data.partition(b"\r\n\r\n")
    lines = head.decode("ascii").split("\r\n")
    status = re.fullmatch(r"HTTP/1\.[01] (\d{3})(?: .*)?", lines[0])
    lengths = [m for line in lines[1:] if (m := re.fullmatch(r"Content-Length:\s*(\d+)", line, re.I))]
    if not separator or not status or len(lengths) != 1 or int(lengths[0][1]) != len(body):
        raise ValueError("Incomplete or invalid wire frame")
    return {"code": int(status[1]), "body": body.decode("utf-8")}


def execute(brs, root, inputs, log, count):
    """Comprueba salida del intérprete y resultados individuales."""
    c = subprocess.run([str(brs), "-r", str(root), *map(str, inputs)],
                       capture_output=True, text=True, check=False)
    log.write_text(c.stdout + c.stderr, encoding="utf-8")
    rows = c.stdout.splitlines()
    if (c.returncode or rows.count("FAILURES= 0") != 1 or
            sum(row.startswith("PASS ") for row in rows) != count or
            any(row.startswith(("FAIL ", "NOT_RUN ")) for row in rows)):
        raise ValueError(f"Characterization failed: {log.name}")
    return rows


def main():
    """Entrega las respuestas C# a los dobles de transporte del canal."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("brs", type=Path)
    parser.add_argument("wire", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--source", type=Path, help="One staged Roku source root")
    args = parser.parse_args()
    channel = replay_channel(ROOT, args.source)
    scripts = bridge_scripts(channel)
    args.output.mkdir()
    frames = {}
    hashes = {}
    for key in ("current", "previous", "rejected", "canceled", "truncated"):
        raw = (args.wire / f"{key}.http").read_bytes()
        hashes[key] = hashlib.sha256(raw).hexdigest()
        if key == "canceled":
            if raw:
                raise ValueError("Canceled output must be empty")
        elif key == "truncated":
            try:
                http_frame(raw)
            except ValueError:
                if not raw.endswith(b"\r\n\r\n") or not raw.startswith(b"HTTP/1.1 200"):
                    raise ValueError("Expected one successful header without its body")
            else:
                raise ValueError("Incomplete response was accepted as a frame")
        else:
            frames[key] = http_frame(raw)
    host = args.output / "bridge"
    host.mkdir()
    (host / "bridge_wire_fixture.json").write_text(json.dumps(frames), encoding="utf-8")
    rows = execute(args.brs, host, [*scripts,
                   TESTS / "check_value.brs", TESTS / "bridge_transport.brs"],
                   args.output / "bridge.log", 35)
    results = [line.removeprefix("SESSION_RESULTS ") for line in rows if line.startswith("SESSION_RESULTS ")]
    if len(results) != 1:
        raise ValueError("Expected one BridgeTask result set")
    player = args.output / "player"
    player.mkdir()
    for folder in ("components", "source"):
        shutil.copytree(channel / folder, player / folder)
    for source in (channel / "manifest", TESTS / "check_value.brs", TESTS / "player_events.brs"):
        shutil.copy2(source, player / source.name)
    shutil.copy2(TESTS / "session_delivery.brs", player / "active_cases.brs")
    (player / "session_results.json").write_text(results[0], encoding="utf-8")
    execute(args.brs, player, [TESTS / "player_host.brs"], args.output / "player.log", 64)
    observable = {"status": "PASS", "wire_sha256": hashes, "bridge_transport": 35,
                  "player_assertions": 64, "native_or_socket_end_to_end": False,
                  "canceled": "empty", "truncated": "headers_only_excluded",
                  "results": json.loads(results[0])}
    (args.output / "replay.json").write_text(json.dumps(observable, indent=2) + "\n")


if __name__ == "__main__":
    main()
