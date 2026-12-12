#!/usr/bin/env bash
set -euo pipefail
source build/env.sh
out=$(mktemp)
python3 -B research/decompile.py Bridge >"$out"
cmp "$out" .agents/workspace/bridge-decompilation/results/coverage.json
python3 -B research/check_context.py
