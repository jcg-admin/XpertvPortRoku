"""Censo por fuente fijada y ocurrencias observadas; no infiere cobertura de ramas."""

import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

from project_management_source_paths import APP_ROOTS, app_relative
BRS = re.compile(r"^\s*(?:sub|function)\s+(\w+)\s*\(", re.I)
CS = re.compile(r"^\s*(?:public|private|protected|internal)\s+"
                r"(?:(?:static|virtual|override|sealed|async)\s+)*"
                r"(?:[\w<>,\[\]?]+\s+)?(\w+)\s*\(")
DIRECTIONS = {
    "startup_catalog": ["OnStart", "OnCategoriesResp", "BeginLiveStartup", "OnVodPageResp"],
    "session": ["TryStartVodViaBridge", "OnBridgeSessionResult", "StopPcBridge"],
    "direct_playback": ["TryStartVod", "PlayUrl", "TryNextVodVariant", "OnVideoState"],
    "hls": ["RunProxy", "AccumulateAndBuild", "IngestManifest"],
    "codec": ["Hardware_CodecSupported", "Hardware_Decode", "PcBridge_LoadHost"],
    "audio": ["PatchPmtPacket", "HandleMenuKey", "AutoSelectSpanishAudio"],
    "subtitles": ["OnSrtParsed", "SubOff"],
    "duration": ["RunVodDur", "FetchVodRange", "ExtractPtsFromTs"],
    "recovery": ["RecoveryWatch", "RecoveryQueue", "OnRecoveryTransition"],
}


def census(repo, revision, traces):
    """Localiza declaraciones e impactos de la campaña instrumentada."""
    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args])

    records = []
    roots = git("ls-tree", "--name-only", "-z", revision, "--", *APP_ROOTS).decode().split("\0")
    roots = [name for name in roots if name]
    if len(roots) != 1:
        raise ValueError(f"Expected exactly one application root in {revision}: {roots}")
    files = git("ls-tree", "-r", "--name-only", "-z", revision, "--", roots[0]).decode().split("\0")
    for path in files:
        extension = Path(path).suffix
        if extension not in {".brs", ".xml", ".cs"}:
            continue
        data = git("show", f"{revision}:{path}")
        result = {"path": path, "kind": extension[1:], "sha256": sha256(data).hexdigest()}
        if extension != ".xml":
            pattern = BRS if extension == ".brs" else CS
            declarations = []
            for number, line in enumerate(data.decode("utf-8-sig").splitlines(), 1):
                match = pattern.match(line)
                if not match:
                    continue
                symbol = match.group(1)
                rel = app_relative(path)
                suites = [suite for suite, report in sorted(traces.items())
                          if symbol.lower() in {n.lower() for n in report.get(rel, {}).get("functions", {})}]
                declarations.append({"symbol": symbol, "line": number, "instrumented_suites": suites})
            result["declarations"] = declarations
        records.append(result)
    types = dict(Counter(item["kind"] for item in records))
    if types != {"brs": 25, "xml": 15, "cs": 2}:
        raise ValueError(f"Unexpected app source population: {types}")
    brs = [fn for file in records if file["kind"] == "brs" for fn in file["declarations"]]
    return {
        "source_revision": revision, "file_counts": types, "production_sources": records,
        "brs_declarations": len(brs), "brs_declarations_hit_by_regression": sum(bool(fn["instrumented_suites"]) for fn in brs),
        "priority_behavior_symbols": DIRECTIONS,
        "limits": ("Hits observe execution only; no branch, statement, physical or full functional coverage. "
                   "Unobserved by this suite is not proof that no other tests exist. XML and C# populations "
                   "are recorded separately; no BrightScript percentage is assigned to them."),
    }


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("repo", type=Path)
    cli.add_argument("revision")
    cli.add_argument("instrumentation", type=Path)
    cli.add_argument("output", type=Path)
    args = cli.parse_args()
    traces = {p.stem: json.loads(p.read_text()) for p in args.instrumentation.glob("*.json")}
    if len(traces) != 11:
        raise ValueError("Expected all eleven regression instrumentations")
    census_data = census(args.repo, args.revision, traces)
    args.output.write_text(json.dumps(census_data, ensure_ascii=False, indent=2) + "\n", encoding="utf8")


if __name__ == "__main__":
    main()
