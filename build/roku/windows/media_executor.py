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
import tempfile

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "build/toolchain"))
from verify_media_tools import unique_fields, verify_media_tools
sys.path.insert(0, str(ROOT / ".agents/tools"))
from integrate_bundles import CHECKOUT_OPTIONS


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
        result.update(exit_code=process.returncode, status="PASS" if process.returncode == 0 and not stderr else "FAIL")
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


def checkout_options(git, output, env, stages):
    """Lee sólo preferencias de saltos y las reaplica sin modificar Git."""
    read_env = {key: val for key, val in env.items()
                if key not in {"GIT_CONFIG_NOSYSTEM", "GIT_CONFIG_GLOBAL"}}
    options = []
    for key, conversion, allowed in CHECKOUT_OPTIONS:
        command = [git, "config", "--get", *([conversion] if conversion else []), key]
        name = key.replace(".", "_")
        stage = capture(name, command, output, ROOT, read_env, 30)
        stages[name] = stage
        raw = (output / f"{name}.stdout").read_bytes()
        if stage["exit_code"] == 1 and not raw and stage["stderr"]["bytes"] == 0:
            stage["status"] = "UNSET"
            continue
        value = raw.decode("ascii").rstrip("\r\n")
        if stage["status"] != "PASS" or value not in allowed:
            stage["status"] = "INVALID_CHECKOUT_OPTION"
            raise ValueError(f"Invalid checkout option: {key}")
        options.extend(["-c", f"{key}={value}"])
    return options


def report_valid(name, report):
    """Admite sólo los resultados estructurados del alcance previsto."""
    if not isinstance(report, dict) or report.get("physical") != "NOT_RUN":
        return False
    if name == "compiler":
        return (report.get("scope") == "bright_script_source_compile"
                and report.get("compile") == "PASS" and report.get("node") == "22.16.0"
                and report.get("brighterscript") == "0.73.9"
                and type(report.get("compile_input_files")) is int
                and report["compile_input_files"] > 0
                and isinstance(report.get("compile_input_sha256"), str)
                and re.fullmatch(r"[0-9a-f]{64}", report["compile_input_sha256"]) is not None
                and report.get("compile_input_globs") == [
                    "source/**/*.*", "components/**/*.*", "images/**/*.*", "locale/**/*", "manifest"]
                and report.get("compile_profile_sha256") == digest(
                    (ROOT / "build/roku/compile-profile.json").read_bytes())
                and report.get("lock_sha256") == digest(
                    (ROOT / "build/toolchain/bsc/package-lock.json").read_bytes())
                and all(report.get(key) is False for key in
                        ("package_generated", "staging_written", "deploy")))
    try:
        actual = [(case["transport"], case["format"], case["observedContainer"], case["decode"])
                  for case in report["cases"]]
        expected = [("progressive_mp4", "mp4", "mp4", "PASS"),
                    ("hls_mpegts", "hls", "hls", "PASS"),
                    ("hls_fmp4", "hls", "hls", "PASS"),
                    ("progressive_mpegts", "ts", "mpegts", "PASS")]
        final = report["finalSegmentLoss"]
        init = report["fmp4InitLoss"]
        fragment = report["fmp4FragmentTruncation"]
        metadata = report["directMp4Metadata"]
        return (report["scope"] == "format_selection_and_real_loopback_decode"
                and report["native_video_node"] == "NOT_RUN" and actual == expected
                and final["failure"] == "http_404" and final["prefixPtsIdentical"] is True
                and final["complete"]["frames"] == 48 and final["missing"]["frames"] == 24
                and init["missing"]["httpStatus"] == 404 and init["missing"]["ffprobe"] == "NONZERO_EXIT"
                and init["restoredPtsIdentical"] is True and init["restored"]["frames"] == 48
                and fragment["httpStatus"] == 200 and fragment["prefixPtsIdentical"] is True
                and fragment["truncated"]["frames"] == 24 and fragment["restored"]["frames"] == 48
                and metadata["framesWithBody"] == 48 and metadata["ptsIdentical"] is True
                and metadata["absentBody"] == {"httpStatus": 404, "ffprobe": "NONZERO_EXIT"}
                and metadata["restored"]["frames"] == 48)
    except (KeyError, TypeError):
        return False


def report_problem(name, raw):
    """Clasifica el fallo sin publicar el contenido de stdout."""
    class DuplicateField(ValueError):
        pass

    def read_fields(pairs):
        try:
            return unique_fields(pairs)
        except ValueError as error:
            raise DuplicateField from error

    def reject_constant(value):
        raise ValueError("Non-JSON numeric constant")

    try:
        report = json.loads(raw.decode("utf-8"), object_pairs_hook=read_fields,
                            parse_constant=reject_constant)
    except UnicodeDecodeError:
        return "INVALID_ENCODING"
    except DuplicateField:
        return "DUPLICATE_FIELD"
    except (ValueError, RecursionError):
        return "INVALID_JSON"
    return None if report_valid(name, report) else "UNEXPECTED_REPORT"


def prepare_source(args, git, record, output, env, target):
    """Compone una sola entrada exacta para los dos consumidores de fuentes."""
    if Path(git).name.lower() not in {"git", "git.exe"}:
        raise ValueError("Use the local Git executable under its standard name")
    proof = output / "source-proof.json"
    command = [sys.executable, "-B", str(ROOT / "build/roku/prepare_sources.py"),
               "--profile", "development", "--revision", args.expected_revision,
               "--proof", str(proof), str(target)]
    # El compositor invoca Git localmente; no restablecer el PATH global.
    source_env = {**env, "PATH": str(Path(git).parent)}
    stage = capture("source", command, output, ROOT, source_env, 180)
    record["stages"]["source"] = stage
    if stage["status"] != "PASS":
        raise ValueError("Could not prepare the exact Roku source")
    try:
        report = json.loads(proof.read_text(encoding="utf-8"), object_pairs_hook=unique_fields)
        valid = (report["source_revision"] == args.expected_revision
                 and report["source_profile"] == "development"
                 and report["source_tree"] in {"composed-roku", "xupertv-roku"}
                 and report["native"] == "NOT_RUN"
                 and report["package_generated"] is False and report["network"] is False
                 and isinstance(report["files"], dict) and "manifest" in report["files"]
                 and report["files"]["manifest"] == digest((target / "manifest").read_bytes())
                 and (report["source_tree"] != "composed-roku" or report.get("source_roots")
                      == ["xupertv-app/src", "xupertv-lib/src"]))
    except (KeyError, TypeError, ValueError, OSError):
        valid = False
    if not valid:
        stage["status"] = "INVALID_REPORT"
        raise ValueError("Unbound Roku source composition")
    record["source_proof"] = {"file": proof.name, "sha256": digest(proof.read_bytes())}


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
    env.update(GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    git_args = [git, "-c", "protocol.allow=never", "-c", "core.fsmonitor=false",
                *checkout_options(git, output, env, record["stages"])]
    for name, arguments, expected in (
        ("identity", ["rev-parse", "HEAD"], args.expected_revision.encode("ascii")),
        ("cleanliness", ["status", "--porcelain=v1", "--untracked-files=all"], b""),
    ):
        stage = capture(name, [*git_args, *arguments], output, ROOT, env, 30)
        record["stages"][name] = stage
        if stage["status"] != "PASS" or (output / f"{name}.stdout").read_bytes().rstrip(b"\r\n") != expected:
            if stage["status"] == "PASS":
                stage["status"] = "UNEXPECTED_CHECKOUT"
            raise ValueError(f"Checkout preflight failed: {name}")

    node, brs, bsc, media = map(local_input, (args.node, args.brs_entry, args.bsc_root, args.media_root))
    if not node.is_file() or not brs.is_file() or brs.suffix.lower() not in {".js", ".mjs"}:
        raise ValueError("Use the private Node binary and its explicit brs JavaScript entry")
    record["media"] = verify_media_tools(local_input(args.media_manifest), args.approved_media_sha256, media)
    record["tool_entry_sha256"] = {name: digest(path.read_bytes()) for name, path in
                                  (("node", node), ("brs_entry", brs))}
    with tempfile.TemporaryDirectory(prefix="source-", dir=output) as temporary:
        source = Path(temporary) / "tree"
        prepare_source(args, git, record, output, env, source)
        commands = (
            ("node_version", [str(node), "--version"], 15, b"v22.16.0"),
            ("brs_version", [str(node), str(brs), "--version"], 15, b"0.45.0"),
            ("compiler", [str(node), str(ROOT / "build/roku/compile_sources.mjs"), "--toolchain", str(bsc), "--source", str(source)], 270, None),
            ("direct_media", [str(node), str(ROOT / "build/roku-only/hls/run_direct_media.mjs"),
                              "--source", str(source), str(brs),
                              str(media / "ffmpeg.exe"), str(media / "ffprobe.exe")], 450, None),
        )
        for name, command, seconds, expected in commands:
            stage = capture(name, command, output, ROOT, env, seconds)
            record["stages"][name] = stage
            if stage["status"] != "PASS":
                return 1
            raw = (output / f"{name}.stdout").read_bytes()
            if expected is not None and raw.rstrip(b"\r\n") != expected:
                stage["status"] = "UNEXPECTED_VERSION"
                return 1
            if expected is None:
                problem = report_problem(name, raw)
                if problem is not None:
                    stage.update(status="INVALID_REPORT", report_problem=problem)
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
    try:
        output = args.output.resolve()
        if not args.output.is_absolute() or output.is_relative_to(ROOT):
            parser.error("Use a new absolute output directory outside the checkout")
        output.mkdir(exist_ok=False)
    except FileExistsError:
        parser.error("Output directory already exists; choose a new directory")
    except OSError as error:
        parser.error(f"Cannot prepare output directory: {error.strerror or type(error).__name__}")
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
