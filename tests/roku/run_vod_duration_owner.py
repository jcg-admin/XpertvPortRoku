"""Comprueba el callback de duración, sin alterar el ejecutor Portal custodiado."""
import argparse
from pathlib import Path

import run_product_probes as probes

SUITE = "vod-duration-owner"


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--brs", required=True, type=Path)
    args = cli.parse_args()
    probes.SUITES[SUITE] = (5, {"components/5ac93.brs": ["OnVodDurDone"]})
    probes.LABELS[SUITE] = {
        "retired node cannot change duration", "old generation cannot change duration",
        "boundary duration cannot change OSD", "owned callback updates open VOD OSD",
        "hidden OSD does not refresh",
    }
    ok, output, diagnostics = probes.run_suite(args.brs.resolve(strict=True), SUITE)
    print(output, end="")
    if diagnostics:
        print(diagnostics, end="")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
