"""Clasifica evidencia de Home existente sin enviar teclas ni inferir desinstalación."""
import argparse
import json
from pathlib import Path

MAX_INPUT = 8 * 1024 * 1024
MAX_TIME_MS = 3600000
TILES = ("unknown", "visible", "not_visible")
ROUTES = ("unknown", "home_tile", "ecp", "not_attempted")


def _time(value):
    return type(value) is int and 0 <= value <= MAX_TIME_MS


def summarize(samples, *, home_ms, relaunch_ms=None, tile="unknown", route="unknown"):
    """Separa observación de slot, primer plano, mosaico y reapertura."""
    if (not _time(home_ms) or (relaunch_ms is not None
                              and (not _time(relaunch_ms) or relaunch_ms <= home_ms))
            or tile not in TILES or route not in ROUTES
            or (relaunch_ms is not None and route == "not_attempted")
            or (relaunch_ms is not None and tile == "not_visible" and route == "home_tile")):
        raise ValueError("invalid_lifecycle_direct_observation")
    if not isinstance(samples, list) or len(samples) > 3600:
        raise ValueError("invalid_lifecycle_samples")
    previous = -1
    before = home = after = slot = "unknown"
    for row in samples:
        if not isinstance(row, dict) or not _time(row.get("elapsed_ms")) or row["elapsed_ms"] < previous:
            raise ValueError("invalid_lifecycle_samples")
        now = previous = row["elapsed_ms"]
        actual = row.get("foreground")
        foreground = {"expected": "expected_foreground", "other": "other_foreground",
                      "different_version": "different_version"}.get(
                          actual if isinstance(actual, str) else None, "unknown")
        if row.get("foreground_issue"):
            foreground = "unknown"
        if now < home_ms:
            before = foreground
        elif relaunch_ms is None or now < relaunch_ms:
            home = foreground
            if row.get("slot_issue"):
                slot = "unknown"
            elif row.get("dev_slot") in ("listed", "not_listed", "unavailable"):
                slot = {"listed": "dev_slot_listed", "not_listed": "dev_slot_not_listed",
                        "unavailable": "unknown"}[row["dev_slot"]]
        else:
            after = foreground
    observed_relaunch = "unknown"
    if (relaunch_ms is not None and before == "expected_foreground" and home == "other_foreground"
            and after == "expected_foreground" and route in ("home_tile", "ecp")):
        observed_relaunch = "expected_foreground_after_action"
    elif relaunch_ms is None and route == "not_attempted":
        observed_relaunch = "not_attempted"
    return {
        "installed_slot_evidence_during_home": slot,
        "foreground_before_home": before,
        "foreground_after_home": home,
        "foreground_after_relaunch": after,
        "home_tile_operator_observation": tile,
        "relaunch_operator_route": route,
        "relaunch_foreground_evidence": observed_relaunch,
        "uninstall_inferred": False,
        "physical_acceptance": "not_adjudicated",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("results", type=Path)
    parser.add_argument("--home-ms", type=int, required=True)
    parser.add_argument("--relaunch-ms", type=int)
    parser.add_argument("--tile", choices=TILES, default="unknown")
    parser.add_argument("--route", choices=ROUTES, default="unknown")
    args = parser.parse_args()
    try:
        with args.results.open("rb") as stream:
            raw = stream.read(MAX_INPUT + 1)
        if len(raw) > MAX_INPUT:
            raise ValueError("invalid_lifecycle_report")
        report = json.loads(raw)
        if (not isinstance(report, dict) or report.get("schema") != "xpr_roku_native_v1"
                or report.get("mode") != "monitor" or not isinstance(report.get("monitor"), dict)):
            raise ValueError("invalid_lifecycle_report")
        result = summarize(report["monitor"].get("samples"), home_ms=args.home_ms,
                           relaunch_ms=args.relaunch_ms, tile=args.tile, route=args.route)
    except (OSError, ValueError):
        parser.exit(2, "invalid_lifecycle_input\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
