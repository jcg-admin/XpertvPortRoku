"""Captura un proceso de arnés explícito. No inicia ni configura Bridge."""
import argparse
from pathlib import Path
import re
import subprocess


def capture(command, working_directory, output_directory, name, timeout):
    """Conserva los bytes y distingue código real, timeout y falta de código."""
    if not command or not re.fullmatch(r"[a-z][a-z0-9-]*", name) or not 0 < timeout <= 300:
        raise ValueError("Invalid harness process arguments")
    evidence = output_directory / f"{name}.exit"
    # Reservar cada archivo sin sobrescribir la evidencia de una ejecución previa.
    with evidence.open("xb") as status:
        outcome = "CAPTURE_INCOMPLETE"
        result = 125
        try:
            with (output_directory / f"{name}.stdout.log").open("xb") as stdout, (
                output_directory / f"{name}.stderr.log"
            ).open("xb") as stderr:
                try:
                    run = subprocess.run(
                        command, cwd=working_directory, stdout=stdout, stderr=stderr,
                        stdin=subprocess.DEVNULL, timeout=timeout, check=False,
                    )
                except subprocess.TimeoutExpired:
                    outcome, result = "TIMEOUT", 124
                except OSError:
                    outcome, result = "START_OR_WAIT_FAILED", 125
                else:
                    if type(run.returncode) is int:
                        outcome = str(run.returncode)
                        result = run.returncode if 0 <= run.returncode <= 255 else 1
                    else:
                        outcome = "EXIT_CODE_UNKNOWN"
        finally:
            status.write((outcome + "\n").encode("ascii"))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("working_directory", type=Path)
    parser.add_argument("output_directory", type=Path)
    parser.add_argument("name")
    parser.add_argument("seconds", type=int)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    return capture(
        args.command, args.working_directory, args.output_directory, args.name, args.seconds
    )


if __name__ == "__main__":
    raise SystemExit(main())
