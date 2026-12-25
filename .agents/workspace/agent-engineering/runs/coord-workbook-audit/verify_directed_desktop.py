"""Verifica evidencia dirigida sin sumar casos a campañas vigentes."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

BASE = "54fca08eeeb1c4d260537e8d0d105f4fa99a2211"
CUSTODY = "b010ee7ab999ccb9a661de00bf87150fc0b9e497"
PREIMAGE = "172e43896b889b5833700216458be55353272f9f"
PREFIX = ".agents/workspace/agent-engineering/runs/coord-post-milestone/product/"
HARNESS = ".agents/tools/languages.py"
SOURCE = "XuperTV Roku vmanguangua fixed/installer/XuperTvBridge.cs"
AUTHORITY = "doc/requirements/audio-selection.rst"


def build(repo):
    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args])
    def data(rev, path):
        return git("show", f"{rev}:{path}")
    def sha(raw):
        return hashlib.sha256(raw).hexdigest()
    git("merge-base", "--is-ancestor", CUSTODY, BASE)
    receipt = data(CUSTODY, PREFIX + "desktop-audio-evidence.json")
    reference = json.loads(receipt)
    spec = [
        ("audio-sparse-indices", "green", 2, "Mapa [(1, 'spa'), (0, 'eng')] OK", "PASS"),
        ("audio-duplicate-index", "red", 14, "ValueError: -map 0:a:1?", "FAIL"),
        ("audio-duplicate-index", "green", 3, "Mapa alterno OK", "PASS"),
        ("audio-ordered-output", "green", 11, "['spa', 'eng'] [880, 440] Hz", "PASS"),
        ("audio-fallback-output", "green", 12, "['eng', 'spa'] [440, 880] Hz", "PASS"),
    ]
    assert reference["audio"]["red_exit"] == 1 and reference["audio"]["green_exit"] == 0
    assert b"formato ambiguo" in data(BASE, AUTHORITY)
    harness = data(CUSTODY, HARNESS)
    assert b"Stream #0:42" in harness and b"duplicate_report" in harness
    rows = []
    for case, phase, line, expected, result in spec:
        path = PREFIX + f"audio-{phase}.log"
        raw = data(CUSTODY, path)
        assert sha(raw) == reference["evidence_sha256"][Path(path).name]
        assert raw == data(BASE, path)
        lines = raw.decode().splitlines()
        if phase == "red":
            line = len(lines)
        observed = lines[line - 1]
        assert expected in observed, (case, phase, line, observed)
        source_rev = PREIMAGE if phase == "red" else CUSTODY
        rows.append({"case": case, "phase": phase, "result": result,
                     "profile": "Desktop Linux .NET runtime / local synthetic FFmpeg",
                     "production_revision": source_rev, "production_source": SOURCE,
                     "production_sha256": sha(data(source_rev, SOURCE)),
                     "harness_revision": CUSTODY, "harness": HARNESS, "harness_sha256": sha(harness),
                     "evidence": path, "line": line, "observed": observed,
                     "evidence_sha256": sha(raw), "authority": AUTHORITY,
                     "pbi": "XPR-PBI-ASIS-D03", "task": "XPR-TSK-ASIS-D03-09",
                     "native": "NOT_RUN", "selection": "directed_non_additive"})
    assert len({(x["case"],x["phase"]) for x in rows}) == len(rows)
    return {"review_revision": BASE, "evidence_revision": CUSTODY,
            "receipt_sha256": sha(receipt), "population_policy": "excluded_from_current_totals",
            "cases": rows}


if __name__ == "__main__":
    print(json.dumps(build(Path(sys.argv[1])), ensure_ascii=False, indent=2))
