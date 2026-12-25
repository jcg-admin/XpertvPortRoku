"""Reejecuta sobres sintéticos sobre el callback productivo de catálogo."""
import argparse
import ast
import json
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
APP = "XuperTV Roku vmanguangua fixed/"
SOURCE = {
    APP + "components/17c82.brs": ("OnCategoriesResp", "LiveCategoryArray", "SetGridError", "InjectFavCategory", "IsFavCat", "GetCatId"),
    APP + "source/a7f19.brs": ("Api_ParseOp",),
    APP + "source/d29a3.brs": ("SafeStr",),
}
CASES = {
    "invalid_primary_fallback": ("{childColumnList:42,list:[]}", "RESULT true|1|loading"),
    "invalid_primary_only": ("{childColumnList:42}", "RESULT false|-1|error"),
    "empty_primary": ("{childColumnList:[]}", "RESULT true|1|loading"),
    "valid_primary": ('{childColumnList:[{id:7}],list:"bad"}', "RESULT true|2|loading"),
    "missing_both": ("{}", "RESULT true|1|loading"),
    "nonobject_data": ("42", "RESULT false|-1|error"),
    "obsolete_node": ("{childColumnList:42}", "RESULT false|-1|loading"),
}
DOUBLES = """
sub RefreshFavCategoryLabel()
end sub
sub BeginLiveStartup()
end sub
function Tern(cond, a, b)
    if cond then return a
    return b
end function
sub LoadItemsForCurrentCategory()
    m.loaded = true
end sub
"""
FRAME = """
sub Main()
    m.navIdx = 0
    m.NAV = [{id:"vivo"}]
    m.favList = []
    m.savedLiveCatIdx = 0
    m.startupActive = false
    m.columnsRetried = false
    m.catTask = {id:"cat",IsSameNode:sameNode}
    m.catCache = {}
    m.loaded = false
    m.gridState = "loading"
    OnCategoriesResp(fixture(FormatJson({returnCode:"0",data:__DATA__}), __NODE__))
    count = -1
    if m.catCache.vivo <> invalid then count = m.catCache.vivo.Count()
    loaded = "false"
    if m.loaded then loaded = "true"
    print "RESULT " + loaded + "|" + count.ToStr() + "|" + m.gridState
end sub
"""


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("repo", type=Path)
    cli.add_argument("brs", type=Path)
    cli.add_argument("revision", help="Use WORKTREE para el código candidato local")
    args = cli.parse_args()
    parts = []
    for path, symbols in SOURCE.items():
        if args.revision == "WORKTREE":
            code = (args.repo / path).read_bytes().decode()
        else:
            code = subprocess.check_output(["git", "-C", str(args.repo), "show",
                                            f"{args.revision}:{path}"]).decode()
        for symbol in symbols:
            match = re.search(rf"^(?:sub|function) {symbol}\(.*?^end (?:sub|function)\b",
                              code, re.M | re.S)
            if match is None and symbol == "LiveCategoryArray":
                continue  # La preimagen no incluye esta guarda.
            if match is None:
                raise ValueError(f"Missing productive declaration: {symbol}")
            parts.append(match[0])
    node = ast.parse((args.repo / ".agents/tools/catalog.py").read_text())
    harness = next(ast.literal_eval(obj.value) for obj in node.body
                   if isinstance(obj, ast.Assign) and any(
                       isinstance(target, ast.Name) and target.id == "HARNESS" for target in obj.targets))
    parts.append(harness.split("sub Main()", 1)[0])
    parts.append(DOUBLES)
    with tempfile.TemporaryDirectory() as tmp:
        file = Path(tmp) / "program.brs"
        for key, (data, expected) in CASES.items():
            source = '{id:"old"}' if key == "obsolete_node" else "m.catTask"
            file.write_text("\n".join(parts) + FRAME.replace("__DATA__", data).replace("__NODE__", source))
            run = subprocess.run([str(args.brs), "-r", str(ROOT / "channel"), str(file)],
                                 text=True, capture_output=True, timeout=15, check=False)
            result = [line for line in run.stdout.splitlines() if line.startswith("RESULT ")]
            error = re.sub(r"(?m)^.*program\.brs", "program.brs", run.stderr).strip()
            print(json.dumps({"case": key, "expected": expected, "observed": result, "exit": run.returncode,
                              "stderr": error, "pass": run.returncode == 0 and not error and result == [expected]},
                             ensure_ascii=False))


if __name__ == "__main__":
    main()
