"""Ejecuta los discriminantes de resolución sin cargar consumidores."""
import json
from pathlib import Path
from consumer_identity_resolution import locate_root, resolve_identity


def evaluate(fixtures):
    """Compara resultados esperados con observaciones de funciones puras."""
    results = []
    for case in fixtures:
        try:
            if case["kind"] == "root":
                observed = locate_root(case["script"], case["markers"])
            else:
                observed = resolve_identity(
                    case["source"], case["forward"], case["inventory"],
                    case["identity"]
                )
        except ValueError as error:
            observed = str(error)
        results.append({"case": case["case"], "expected": case["expected"],
                        "observed": observed,
                        "pass": observed == case["expected"]})
    return results


if __name__ == "__main__":
    fixture_path = Path(__file__).with_name("consumer_fixtures.json")
    population = json.loads(fixture_path.read_text())
    report = evaluate(population)
    print(json.dumps(report, sort_keys=True, indent=2))
    raise SystemExit(not all(row["pass"] for row in report))
