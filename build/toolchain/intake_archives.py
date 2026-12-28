"""Incorpora archivos comprobados a una caché local; no descarga ni instala."""

import argparse
import os
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory

from verify_archive import parse_manifest, require_archive, verify_archive


PINS = Path(__file__).resolve().parent
PROFILES = {
    "windows-node-x64": (("node-v22.16.0-win-x64.zip", "sha256"),),
    "windows-x64": (
        ("dotnet-sdk-8.0.428-win-x64.zip", "sha512"),
        ("net48.nupkg", "sha256"),
    ),
}


def intake(profile, staging, cache):
    """Valida todos los insumos antes de añadir entradas sin sobrescribir."""
    if staging.resolve() == cache.resolve():
        raise ValueError("staging_and_cache_must_differ")
    expected = []
    for name, algorithm in PROFILES[profile]:
        pin_name = "node-windows.sha256" if profile == "windows-node-x64" else f"downloads.{algorithm}"
        pins = parse_manifest(PINS / pin_name, algorithm)
        if name not in pins:
            raise ValueError(f"pin_missing: {name}")
        expected.append((name, algorithm, pins[name]))

    cache.mkdir(parents=True, exist_ok=True)
    results = {}
    pending = []
    for name, algorithm, digest in expected:
        path = cache / name
        try:
            path.lstat()
        except FileNotFoundError:
            pending.append((name, algorithm, digest))
        else:
            verify_archive(path, algorithm, digest)
            results[name] = "reused"

    if pending:
        with TemporaryDirectory(prefix=".intake-", dir=cache) as temporary:
            scratch = Path(temporary)
            for name, algorithm, digest in pending:
                source = staging / name
                require_archive(source)
                copy = scratch / name
                shutil.copyfile(source, copy)
                verify_archive(copy, algorithm, digest)
            for name, _, _ in pending:
                # El enlace se crea sólo si el destino no existe; no hay reemplazo alterno.
                try:
                    os.link(scratch / name, cache / name)
                except OSError as exc:
                    raise ValueError(f"cache_publish_failed: {name}: {exc}") from exc
                results[name] = "stored"
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", required=True, choices=tuple(PROFILES))
    parser.add_argument("--staging", required=True, type=Path)
    parser.add_argument("--cache", required=True, type=Path)
    args = parser.parse_args()
    try:
        for name, disposition in intake(args.profile, args.staging, args.cache).items():
            print(f"{name}: {disposition}")
    except (OSError, ValueError) as exc:
        print(exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
