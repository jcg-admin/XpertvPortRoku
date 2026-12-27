"""Comprueba salidas Desktop explícitas sin ejecutar ni construir archivos PE."""

import argparse
import importlib.util
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


def backend_contract():
    path = ROOT / "build/declarative/managed_build.py"
    spec = importlib.util.spec_from_file_location("xpr_owned_desktop_contract", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def verify_outputs(bridge, installer, channel, authorization, digest, revision, profile,
                   *, backend=None):
    """Usa el contrato de admisión vigente y exige el recurso propio adjudicado."""
    paths = tuple(Path(item).absolute() for item in (bridge, installer, channel, authorization))
    if len(set(paths)) != len(paths) or any(
            path.resolve(strict=True) != path or not path.is_file() for path in paths):
        raise ValueError("Entradas Desktop indirectas, repetidas o ausentes")
    bridge, installer, channel, authorization = paths
    contract = backend if backend is not None else backend_contract()
    expected = contract.approved_resource(revision, profile, authorization, digest)
    channel_bytes = contract.validate_input(channel, expected)
    return {"bridge": contract.check_emitted("Bridge", bridge.read_bytes()),
            "installer": contract.check_emitted("Installer", installer.read_bytes(),
                                                 channel_bytes, expected),
            "executed": False, "package_generated": False}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("bridge", "installer", "channel", "authorization"):
        parser.add_argument("--" + name, type=Path, required=True)
    parser.add_argument("--authorization-sha256", required=True)
    parser.add_argument("--revision", required=True)
    parser.add_argument("--profile", choices=("optimized", "diagnostic"), required=True)
    args = parser.parse_args()
    print(json.dumps(verify_outputs(args.bridge, args.installer, args.channel, args.authorization,
                                    args.authorization_sha256, args.revision, args.profile),
                     indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
