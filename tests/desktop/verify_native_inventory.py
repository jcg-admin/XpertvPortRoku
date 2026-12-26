"""Genera el inventario y verifica el verificador, sin ejecutar casos Windows."""

import argparse
import json
import subprocess
from pathlib import Path


def main():
    """Usa el SDK local para ejecutar únicamente inventario y análisis puro."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dotnet", type=Path)
    parser.add_argument("executable", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir()
    config = args.output / "inventory.runtimeconfig.json"
    config.write_text(json.dumps({"runtimeOptions": {"tfm": "net8.0", "framework": {
        "name": "Microsoft.NETCore.App", "version": "8.0.34"}}}), encoding="utf-8")
    prefix = [str(args.dotnet.resolve()), "exec", "--runtimeconfig", str(config.resolve()),
              str(args.executable.resolve())]
    catalog = subprocess.check_output(prefix + ["--list-native-cases"], timeout=30)
    expected = catalog.decode().splitlines()
    if not expected or any(not name.strip() for name in expected) or len(expected) != len(set(expected)):
        raise ValueError("Empty or duplicate native inventory")
    path = args.output / "expected-cases.txt"
    path.write_bytes(catalog)
    success = ["PASS " + name for name in expected]
    cases = [
        ("complete", success, [], 0, 0),
        ("missing", success[1:], [], 0, 3),
        ("duplicate", success + success[:1], [], 0, 3),
        ("foreign", success + ["PASS Extra case"], [], 0, 3),
        ("timeout", success[:6], [], 124, 3),
        ("wrong_stream", success[1:], success[:1], 0, 3),
        ("failed", success[1:], ["FAIL " + expected[0] + ": fixture"], 1, 1),
        ("unavailable", success[1:], ["NOT_RUN " + expected[0] + ": fixture"], 2, 2),
        ("bad_exit", success, [], 1, 3),
        ("malformed_failure_marker", success, ["FAIL\t" + expected[0] + ": fixture"], 0, 3),
    ]
    outcomes = {}
    for name, stdout, stderr, exit_code, want in cases:
        out, err = (args.output / (name + suffix) for suffix in (".stdout", ".stderr"))
        out.write_text("\n".join(stdout) + "\n", encoding="utf-8")
        err.write_text("\n".join(stderr) + "\n", encoding="utf-8")
        result = subprocess.run(prefix + ["--verify-native-results", str(path), str(out), str(err),
                                          str(exit_code)], capture_output=True, timeout=15)
        if result.returncode != want:
            raise ValueError(f"Unexpected validator outcome: {name}: {result.returncode}")
        outcomes[name] = result.returncode
    for wrong in (["--verify-native-results"], ["--unknown"]):
        check = subprocess.run(prefix + wrong, capture_output=True, timeout=15)
        if check.returncode != 3 or b"PASS " in check.stdout:
            raise ValueError("Malformed validator options were not fail-closed")
    print(json.dumps({"catalog_size": len(expected), "validator_outcomes": outcomes,
                      "malformed_invocation_controls": 2,
                      "native_cases_executed": 0}, indent=2))


if __name__ == "__main__":
    main()
