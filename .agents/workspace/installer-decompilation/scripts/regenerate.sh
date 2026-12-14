#!/usr/bin/env bash
set -euo pipefail
source build/env.sh
out=$(mktemp)
python3 -B .agents/tools/decompile.py Installer >"$out"
cmp "$out" .agents/workspace/installer-decompilation/results/coverage.json
python3 -B .agents/tools/check_context.py
