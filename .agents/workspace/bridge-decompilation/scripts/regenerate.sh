#!/usr/bin/env bash
set -euo pipefail
source build/env.sh
out=$(mktemp)
python3 -B .agents/tools/decompile.py Bridge >"$out"
cmp "$out" .agents/workspace/bridge-decompilation/results/coverage.json
python3 -B .agents/tools/check_context.py
