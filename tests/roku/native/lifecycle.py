"""Clasifica evidencia de Home existente sin enviar teclas ni inferir desinstalación."""
import argparse
import json
from pathlib import Path

MAX_INPUT = 8 * 1024 * 1024
MAX_TIME_MS = 3600000
TILES = ("unknown", "visible", "not_visible")
ROUTES = ("unknown", "home_tile", "ecp", "not_attempted", "home_tile_blocked")
PRODUCT_VERSIONS = frozenset(("2.0.52", "2.0.54", "2.0.55"))
ENGINEERING_VERSIONS = frozenset(("2.0.53", "2.0.154"))


def _time(value):
    return type(value) is int and 0 <= value <= MAX_TIME_MS


def summarize(samples, *, home_ms, relaunch_ms=None, tile="unknown", route="unknown"):
    """Separa observación de slot, primer plano, mosaico y reapertura."""
    if (not _time(home_ms) or (relaunch_ms is not None
                              and (not _time(relaunch_ms) or relaunch_ms <= home_ms))
            or tile not in TILES or route not in ROUTES
            or (relaunch_ms is not None and route == "not_attempted")
            or (route == "home_tile_blocked" and (relaunch_ms is not None or tile != "not_visible"))
            or (relaunch_ms is not None and tile == "not_visible" and route == "home_tile")):
        raise ValueError("invalid_lifecycle_direct_observation")
    if not isinstance(samples, list) or len(samples) > 3600:
        raise ValueError("invalid_lifecycle_samples")
    previous = -1
    before = home = after = slot = "unknown"
    slot_reason = "slot_not_observed_during_home"
    slot_values = set()
    for row in samples:
        if not isinstance(row, dict) or not _time(row.get("elapsed_ms")) or row["elapsed_ms"] < previous:
            raise ValueError("invalid_lifecycle_samples")
        now = previous = row["elapsed_ms"]
        actual = row.get("foreground")
        foreground = {"expected": "expected_foreground", "other": "other_foreground",
                      "different_version": "different_version"}.get(
                          actual if isinstance(actual, str) else None, "unknown")
        expected = row.get("expected_app_foreground")
        if (row.get("foreground_issue")
                or (type(expected) is bool and expected != (foreground == "expected_foreground"))
                or ("expected_app_foreground" in row and type(expected) is not bool)):
            foreground = "unknown"
        if now < home_ms:
            before = foreground
        elif relaunch_ms is None or now < relaunch_ms:
            home = foreground
            if row.get("slot_issue"):
                slot = "unknown"
                slot_reason = ("slot_query_forbidden" if row["slot_issue"] == "ecp_http_403"
                               else "slot_query_unavailable")
            elif row.get("dev_slot") == "unavailable":
                slot = "unknown"
                slot_reason = "slot_query_unavailable"
            elif row.get("dev_slot") in ("listed", "not_listed"):
                slot_values.add(row["dev_slot"])
                slot = "dev_slot_" + row["dev_slot"]
                slot_reason = "slot_query_observed"
        else:
            after = foreground
    if len(slot_values) > 1:
        slot = "unknown"
        slot_reason = "slot_observations_conflict"
    observed_relaunch = "unknown"
    if (relaunch_ms is not None and before == "expected_foreground" and home == "other_foreground"
            and after == "expected_foreground" and route in ("home_tile", "ecp")):
        observed_relaunch = "expected_foreground_after_action"
    elif relaunch_ms is None and route == "not_attempted":
        observed_relaunch = "not_attempted"
    return {
        "installed_slot_evidence_during_home": slot,
        "installed_slot_evidence_reason": slot_reason,
        "foreground_before_home": before,
        "foreground_after_home": home,
        "foreground_after_relaunch": after,
        "home_tile_operator_observation": tile,
        "relaunch_operator_route": route,
        "home_menu_relaunch_operator_result": ("blocked_by_missing_tile"
                                                 if route == "home_tile_blocked" else "unknown"),
        "relaunch_foreground_evidence": observed_relaunch,
        "uninstall_inferred": False,
        "physical_acceptance": "not_adjudicated",
    }



def summarize_report(report, **observations):
    """Distingue consola LAB, ECP y aplicabilidad sin homologar identidades."""
    if (not isinstance(report, dict) or report.get("schema") != "xpr_roku_native_v1"
            or report.get("mode") != "monitor" or not isinstance(report.get("monitor"), dict)):
        raise ValueError("invalid_lifecycle_report")
    monitor = report["monitor"]
    result = summarize(monitor.get("samples"), **observations)
    artifact = report.get("artifact")
    version = artifact.get("version") if isinstance(artifact, dict) else None
    version = version if isinstance(version, str) else None
    if version in ENGINEERING_VERSIONS:
        scope = "engineering_profile"
        applicable = "not_applicable_to_product"
    elif version in PRODUCT_VERSIONS:
        scope = "reported_product_profile"
        applicable = "eligible_for_separate_review"
    else:
        scope = "unverified_profile"
        applicable = "unknown"
    if monitor.get("console_only") is True:
        for field in ("installed_slot_evidence_during_home", "foreground_before_home",
                      "foreground_after_home", "foreground_after_relaunch"):
            result[field] = "unknown"
        result["installed_slot_evidence_reason"] = "slot_not_queried_console_only"
        if result["relaunch_foreground_evidence"] != "not_attempted":
            result["relaunch_foreground_evidence"] = "unknown"
    result.update(profile_scope=scope, product_lifecycle_applicability=applicable)
    return result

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
        result = summarize_report(report, home_ms=args.home_ms, relaunch_ms=args.relaunch_ms,
                                  tile=args.tile, route=args.route)
    except (OSError, ValueError):
        parser.exit(2, "invalid_lifecycle_input\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
