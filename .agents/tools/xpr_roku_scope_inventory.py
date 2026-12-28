"""Calcula líneas e identificadores explícitos desde revisiones Git."""

import argparse
import json
from pathlib import Path
import re
import subprocess

SOURCES = (
    "xupertv-roku/components/HomeScreen.brs",
    "xupertv-roku/components/HomeScreen/HomeScreen.brs",
    "xupertv-roku/components/VideoPlayer.brs",
    "xupertv-roku/components/VideoPlayer/VideoPlayer.brs",
    "xupertv-roku/components/Tasks/TsAudioProxy.brs",
    "xupertv-roku/components/playback/audio/TsAudioProxy.brs",
    "xupertv-roku/components/VideoPlayer/audio/TsAudioProxy.brs",
)
DECLARATION = re.compile(rb"^\s*(?:sub|function)\s+(v4a\d{2}|q9?)\s*\(", re.I)


def inventory(root, revision):
    """Cuenta líneas físicas e identificadores; no evalúa calidad ni aceptación."""
    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args])

    full = git("rev-parse", revision).decode().strip()
    paths = git("ls-tree", "-r", "--name-only", "-z", full, "--", "xupertv-roku")
    counters = {}
    declarations = []
    for path in paths.decode().split("\0"):
        if not path.endswith(".brs"):
            continue
        lines = git("show", f"{full}:{path}").splitlines()
        if path in SOURCES:
            counters[path] = len(lines)
        for ordinal, line in enumerate(lines, 1):
            match = DECLARATION.match(line)
            if match:
                declarations.append({"path": path, "line": ordinal, "name": match[1].decode()})
    return {
        "revision": full, "physical_lines_including_final_unterminated_line": counters,
        "total_physical_lines": sum(counters.values()),
        "v4a_declarations": sum(record["name"].lower().startswith("v4a") for record in declarations),
        "matching_declarations": len(declarations), "declarations": declarations,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revisions", nargs="+")
    arguments = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    print(json.dumps({
        "method": "Git blobs splitlines; anchored declaration pattern v4aNN or q/q9",
        "historical_48_definition": "not_located_not_comparable",
        "revisions": [inventory(root, revision) for revision in arguments.revisions],
    }, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
