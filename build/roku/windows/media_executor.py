"""Ejecuta compilación y fixtures sintéticos en Windows x64 sin empaquetar."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "build/toolchain"))
from verify_media_tools import verify_media_tools


def local_input(path):
    """Exige una entrada explícita sin alias, enlaces ni rutas de red."""
    if not path.is_absolute() or str(path).startswith(("\\\\", "//")):
        raise ValueError("Expected an absolute local input")
    if path.resolve(strict=True) != path or any(
        getattr(entry.lstat(), "st_file_attributes", 0) & 0x400
        for entry in (path, *path.parents)
    ):
        raise ValueError("Reparse points and aliases are not accepted")
    return path


def digest(data):
    return hashlib.sha256(data).hexdigest()


def capture(name, command, output, checkout, env, seconds):
    """Conserva los bytes recibidos y distingue salida, timeout y arranque."""
    result = {"command": command, "timeout_seconds": seconds, "exit_code": None}
    try:
        process = subprocess.run(command, cwd=checkout, env=env, timeout=seconds,
                                 stdin=subprocess.DEVNULL, capture_output=True)
        stdout, stderr = process.stdout, process.stderr
        result.update(exit_code=process.returncode, status="PASS" if process.returncode == 0 else "FAIL")
    except subprocess.TimeoutExpired as error:
        stdout, stderr = error.stdout or b"", error.stderr or b""
        result["status"] = "TIMEOUT"
    except OSError as error:
        stdout, stderr = b"", b""
        result.update(status="NOT_STARTED", launch_error=str(error))
    for stream, data in (("stdout", stdout), ("stderr", stderr)):
        filename = f"{name}.{stream}"
        (output / filename).write_bytes(data)
        result[stream] = {"file": filename, "bytes": len(data), "sha256": digest(data)}
    return result


def execute(args, record, output):
    if sys.platform != "win32" or platform.machine().lower() not in {"amd64", "x86_64"}:
        raise ValueError("Windows x64 required")
    if not args.offline_confirmed or not re.fullmatch(r"[0-9a-f]{40}", args.expected_revision):
        raise ValueError("An offline declaration and exact revision are required")
    git = str(local_input(args.git))
    env = {k: v for k, v in os.environ.items()
           if k.upper() not in {"NODE_OPTIONS", "NODE_PATH", "PATH"} and not k.upper().startswith("GIT_")}
    env["GIT_CONFIG_NOSYSTEM"] = "1"
    env["GIT_CONFIG_GLOBAL"] = os.devnull
    env["GIT_OPTIONAL_LOCKS"] = "0"
    for name, arguments, expected in (
        ("identity", ["rev-parse", "HEAD"], args.expected_revision.encode("ascii")),
        ("cleanliness", ["status", "--porcelain=v1", "--untracked-files=all"], b""),
    ):
        stage = capture(name, [git, *arguments], output, ROOT, env, 30)
        record["stages"][name] = stage
        if stage["status"] != "PASS" or (output / f"{name}.stdout").read_bytes().rstrip(b"\r\n") != expected:
            raise ValueError(f"Checkout preflight failed: {name}")

    node, brs, bsc, media = map(local_input, (args.node, args.brs_entry, args.bsc_root, args.media_root))
    if not node.is_file() or not brs.is_file() or brs.suffix.lower() not in {".js", ".mjs"}:
        raise ValueError("Use the private Node binary and its explicit brs JavaScript entry")
    record["media"] = verify_media_tools(local_input(args.media_manifest), args.approved_media_sha256, media)
    record["tool_entry_sha256"] = {name: digest(path.read_bytes()) for name, path in
                                  (("node", node), ("brs_entry", brs))}
    commands = (
        ("node_version", [str(node), "--version"], 15, b"v22.16.0"),
        ("brs_version", [str(node), str(brs), "--version"], 15, b"0.45.0"),
        ("compiler", [str(node), str(ROOT / "build/roku/compile_sources.mjs"), "--toolchain", str(bsc)], 270, None),
        ("direct_media", [str(node), str(ROOT / "build/roku-only/hls/run_direct_media.mjs"), str(brs),
                          str(media / "ffmpeg.exe"), str(media / "ffprobe.exe")], 450, None),
    )
    for name, command, seconds, expected in commands:
        stage = capture(name, command, output, ROOT, env, seconds)
        record["stages"][name] = stage
        if stage["status"] != "PASS":
            return 1
        if expected is not None and (output / f"{name}.stdout").read_bytes().rstrip(b"\r\n") != expected:
            stage["status"] = "UNEXPECTED_VERSION"
            return 1
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("git", "node", "brs-entry", "bsc-root", "media-root", "media-manifest", "output"):
        parser.add_argument("--" + name, required=True, type=Path)
    parser.add_argument("--approved-media-sha256", required=True)
    parser.add_argument("--expected-revision", required=True)
    parser.add_argument("--offline-confirmed", action="store_true")
    args = parser.parse_args()
    output = args.output.resolve()
    if not args.output.is_absolute() or output.is_relative_to(ROOT):
        parser.error("Use a new absolute output directory outside the checkout")
    output.mkdir(exist_ok=False)
    record = {"schema": "xpr_windows_media_executor_v1", "revision": args.expected_revision,
              "physical": "NOT_RUN", "native_video_node": "NOT_RUN", "stages": {},
              "status": "BLOCKED"}
    try:
        code = execute(args, record, output)
        record["status"] = "PASS" if code == 0 else "FAIL"
        return code
    except (OSError, ValueError) as error:
        record["blocked_reason"] = str(error)
        return 2
    finally:
        (output / "execution.json").write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main())
