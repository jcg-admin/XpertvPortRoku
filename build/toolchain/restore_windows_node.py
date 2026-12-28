"""Restaura brs o BrighterScript desde una caché privada, sin red ni activación."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys

from verify_archive import require_archive


TOOLCHAIN = Path(__file__).resolve().parent
REPO = TOOLCHAIN.parents[1]
LOTS = {
    "brs": ("0.45.0", "node_modules/brs/bin/cli.js"),
    "bsc": ("0.73.9", "node_modules/brighterscript/dist/cli.js"),
}


def check_output(args, expected, diagnostic, env, cwd):
    """Comprueba la versión emitida por el ejecutable seleccionado."""
    result = subprocess.run(
        [str(arg) for arg in args], cwd=cwd, env=env, timeout=30,
        check=True, stdout=subprocess.PIPE, encoding="utf-8",
    )
    if result.stdout.strip() != expected:
        raise ValueError(diagnostic)


def restore_lot(lot, node_home, cache, output):
    """Usa sólo los manifiestos versionados y nunca altera el checkout."""
    node_home = node_home.resolve(strict=True)
    cache = cache.resolve(strict=True)
    output = output.resolve()
    if not cache.is_dir() or output.is_relative_to(cache) or cache.is_relative_to(output):
        raise ValueError("use_separate_offline_cache")
    if output.is_relative_to(REPO) or output.is_relative_to(node_home):
        raise ValueError("use_private_output_outside_checkout_and_sdk")
    node = node_home / "node.exe"
    npm = node_home / "node_modules/npm/bin/npm-cli.js"
    for path in (node, npm):
        require_archive(path)
    env = {key: value for key, value in os.environ.items()
           if key.upper() not in {"NODE_OPTIONS", "NODE_PATH"}
           and not key.upper().startswith("NPM_CONFIG_")}
    check_output([node, "--version"], "v22.16.0", "unexpected_node_version", env, node_home)
    check_output([node, npm, "--version"], "10.9.2", "unexpected_npm_version", env, node_home)
    output.mkdir()
    try:
        for name in ("package.json", "package-lock.json"):
            shutil.copyfile(TOOLCHAIN / lot / name, output / name)
        lock = (output / "package-lock.json").read_bytes()
        for config in ("user.npmrc", "global.npmrc"):
            (output / config).touch(exist_ok=False)
        subprocess.run(
            [str(node), str(npm), "ci", "--offline", "--ignore-scripts", "--no-audit",
             "--no-fund", "--no-update-notifier", "--no-bin-links", "--cache", str(cache),
             "--userconfig", str(output / "user.npmrc"),
             "--globalconfig", str(output / "global.npmrc")],
            cwd=output, env=env, check=True, timeout=180,
        )
        if (output / "package-lock.json").read_bytes() != lock:
            raise ValueError("locked_inputs_changed")
        version, entry = LOTS[lot]
        check_output([node, output / entry, "--version"], version,
                     "unexpected_tool_version", env, output)
        host_platform, host_architecture = platform.system(), platform.machine()
        windows_x64 = host_platform == "Windows" and host_architecture.casefold() in ("amd64", "x86_64")
        receipt = {
            "lot": lot, "node_version": "22.16.0", "npm_version": "10.9.2",
            "tool_version": version, "entry": entry, "offline": True,
            "lock_sha256": hashlib.sha256(lock).hexdigest(),
            "host_platform": host_platform, "host_architecture": host_architecture,
            "windows_x64_restore": "COMPLETED" if windows_x64 else "NOT_RUN",
            "product_qualification": "NOT_RUN", "activation": "NOT_GRANTED",
        }
        (output / "restore-receipt.json").write_text(json.dumps(receipt, indent=2) + "\n",
                                                    encoding="utf-8")
    except (OSError, ValueError, subprocess.SubprocessError):
        shutil.rmtree(output)
        raise
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lot", choices=tuple(LOTS))
    parser.add_argument("--node-home", required=True, type=Path)
    parser.add_argument("--cache", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    try:
        print(json.dumps(restore_lot(args.lot, args.node_home, args.cache, args.output), indent=2))
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
