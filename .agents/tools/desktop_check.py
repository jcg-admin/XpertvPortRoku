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


def verify_bridge(bridge, *, backend=None):
    """Comprueba el binario propio Bridge sin ejecutarlo."""
    path = Path(bridge).absolute()
    if path.resolve(strict=True) != path or not path.is_file():
        raise ValueError("Entrada Bridge ausente o indirecta")
    contract = backend if backend is not None else backend_contract()
    return {"bridge": contract.check_emitted("Bridge", path.read_bytes()),
            "executed": False, "package_generated": False}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bridge", required=True, type=Path)
    args = parser.parse_args()
    print(json.dumps(verify_bridge(args.bridge), indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
