"""Comprueba todas las filas de datos y los valores calculados del Dashboard."""
import argparse
import fnmatch
import hashlib
import json
import re
from pathlib import Path

from openpyxl import load_workbook

FIRST = 6
RANGE = re.compile(r"(?:'([^']+)'|([^!]+))!\$([A-Z]+)\$(\d+):\$([A-Z]+)\$(\d+)")


# Una lista de argumentos no contiene paréntesis salvo dentro de comillas.
CALL_BODY = r"""(?:[^()"'\r\n]|"[^"\r\n]*"|'[^'\r\n]*')*"""
COUNTIF_TERM = rf"COUNTIF\({CALL_BODY}\)"
COUNTIF_SUM = re.compile(rf"={COUNTIF_TERM}(?:\+{COUNTIF_TERM})+")


def clean(value):
    return None if value == "" else value


def resolved(formula, sheets, dash):
    link = re.fullmatch(r"=(B\d+)", formula)
    if link:
        return resolved(dash[link.group(1)].value, sheets, dash)
    if COUNTIF_SUM.fullmatch(formula):
        return sum(resolved("=" + term.group(), sheets, dash)
                   for term in re.finditer(COUNTIF_TERM, formula))
    call = re.fullmatch(rf"=(COUNTA|COUNTBLANK|COUNTIF|COUNTIFS|SUMIF)\(({CALL_BODY})\)", formula)
    if not call:
        raise ValueError(f"Unexpected dashboard formula: {formula}")
    name, raw = call.groups()
    args = raw.split(",")
    ranges = []
    patterns = []
    for arg in args:
        found = RANGE.fullmatch(arg)
        if not found:
            if not arg.startswith('"') or not arg.endswith('"'):
                raise ValueError(f"Unexpected formula argument: {arg}")
            patterns.append(arg[1:-1].casefold())
            continue
        quoted, plain, first_column, first_row, last_column, last_row = found.groups()
        assert first_column == last_column
        sheet = sheets[quoted or plain]
        values = sheet["rows"]
        column = 0
        for letter in first_column:
            column = column * 26 + ord(letter) - ord("A") + 1
        column -= 1
        ranges.append([clean(values[i][column]) if i < len(values) else None
                       for i in range(int(first_row) - FIRST, int(last_row) - FIRST + 1)])
    if name == "COUNTA":
        return sum(value is not None for value in ranges[0])
    if name == "COUNTBLANK":
        return sum(value is None for value in ranges[0])
    if name == "SUMIF":
        keys, amounts = ranges
        pattern, = patterns
        return sum(amount for key, amount in zip(keys, amounts, strict=True)
                   if key is not None and fnmatch.fnmatchcase(str(key).casefold(), pattern)
                   and type(amount) is int)
    assert len(ranges) == len(patterns)
    return sum(all(value is not None and fnmatch.fnmatchcase(str(value).casefold(), pattern)
                   for value, pattern in zip(items, patterns))
               for items in zip(*ranges, strict=True))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("workbook", type=Path)
    parser.add_argument("recalculated", type=Path)
    args = parser.parse_args()
    data = json.loads(args.model.read_bytes())
    sheets = data["sheets"]
    book = load_workbook(args.workbook)
    cached = load_workbook(args.recalculated, data_only=True)
    assert book.sheetnames == cached.sheetnames == list(sheets)
    checked_cells = 0
    for name, sheet in sheets.items():
        if name == "Dashboard":
            continue
        for i, values in enumerate([sheet["headers"], *sheet["rows"]], FIRST - 1):
            for j, value in enumerate(values, 1):
                for version in (book, cached):
                    got = version[name].cell(i, j).value
                    assert clean(got) == clean(value), (name, i, j, value, got)
                checked_cells += 1
    dash = book["Dashboard"]
    checked_formulas = 0
    for row in dash.iter_rows():
        for cell in row:
            if cell.data_type == "f":
                want = resolved(cell.value, sheets, dash)
                got = cached[dash.title][cell.coordinate].value
                assert type(got) is int and got == want, (cell.coordinate, got, want)
                checked_formulas += 1
    errors = sum(c.data_type == "e" for ws in cached for row in ws.iter_rows() for c in row)
    policy = data["summary"]["operational"]["dependencies"]
    expected_formulas = (97 + int("mandatory_historical_excluded" in policy)
                         + 2 * int("hybrid_readiness" in data["summary"])
                         + int("portal_continuation" in data["summary"])
                         + 2 * int("network_autonomy" in data["summary"])
                         + 2 * int("d05_successor_adjudication" in data["summary"])
                         + 2 * int("roku_physical_diagnostic" in data["summary"])
                         + 4 * int("roku_only_candidate" in data["summary"])
                         + 2 * int("roku_only_hls" in data["summary"])
                         + 2 * int("roku_native_campaign" in data["summary"])
                         + 2 * int("roku_catalog_recovery" in data["summary"])
                         + 3 * int("roku_catalog_physical" in data["summary"])
                         + 5 * int("parallel_qualification" in data["summary"])
                         + 5 * int("roku_consolidated_0005" in data["summary"])
                         + 3 * int("roku_consolidated_0006" in data["summary"])
                         + 4 * int("c06_evidence_classification" in data["summary"])
                         + int("roku_diagnostics_source_gates" in data["summary"])
                         + 2 * int("c06_component_aliases" in data["summary"])
                         + int("roku_identity_source_records" in data["summary"])
                         + int("roku_legacy_python_paths" in data["summary"])
                         + 2 * int("roku_naming_contract" in data["summary"])
                         + int("roku_scenegraph_ui_local" in data["summary"])
                         + int("roku_strict_tdd_local" in data["summary"])
                         + int("roku_portal_routing_local" in data["summary"])
                         + int("roku_catalog_playback_local" in data["summary"])
                         + int("roku_search_native_local" in data["summary"])
                         + int("roku_direct_play_tdd" in data["summary"])
                         + int("roku_direct_play_loopback" in data["summary"])
                         + int("roku_local_continuity_tdd" in data["summary"]))
    assert not errors and checked_formulas == expected_formulas
    print(json.dumps({
        "head": data["summary"]["requirements_audit"]["source_head"],
        "worksheets": len(sheets),
        "data_cells_compared": checked_cells,
        "dashboard_formulas_verified": checked_formulas,
        "formula_errors": errors,
        "candidate_sha256": hashlib.sha256(args.recalculated.read_bytes()).hexdigest(),
        "audit": data["summary"]["requirements_audit"],
    }, indent=2))


if __name__ == "__main__":
    main()
