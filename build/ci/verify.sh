#!/bin/sh
# Verificación pública: sólo fuentes y pruebas sintéticas, sin empaquetar.
set -eu

if [ "$#" -gt 1 ]; then
    printf '%s\n' 'Usage: sh build/ci/verify.sh [BASE_REVISION]' >&2
    exit 2
fi
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0

base=${1-}
head=$(git rev-parse --verify 'HEAD^{commit}')
if [ "$#" -eq 0 ]; then
    base=$(git rev-parse --verify 'HEAD^1')
fi
case "$base" in
    ''|*[!0-9a-f]*) valid=false ;;
    *) valid=true ;;
esac
if [ "$valid" = false ] || [ "${#base}" -ne 40 ] ||
    [ "$base" = "$head" ] ||
    ! git -c protocol.allow=never merge-base --is-ancestor "$base" "$head"; then
    printf '%s\n' 'Expected an exact Git integration base ancestral to HEAD' >&2
    exit 2
fi
if [ -n "$(git status --porcelain)" ]; then
    printf '%s\n' 'Expected a clean checkout for public verification' >&2
    exit 2
fi

python=${PYTHON:-python3}
git diff --check "$base..$head"
git fsck --strict --no-dangling
"$python" -B .agents/tools/git_gate.py "$base..$head"
"$python" -B .agents/tools/verify.py --check structure
"$python" -B -m unittest discover -s tests/ci
"$python" -B -m unittest discover -s tests/toolchain -p test_environment_profiles.py
"$python" -B -m unittest discover -s build/roku

# El contrato público de propuesta es la fuente de verdad para el corte LAB.
contract=.agents/workspace/build-engineering/runs/coord-roku-lab-preflight/corrected-source/first-construction-for-review.json
revision=$("$python" -B -c 'import json, sys
from pathlib import Path
print(json.loads(Path(sys.argv[1]).read_bytes())["revision"])' "$contract")
sh build/roku/plan_package.sh check-plan "$revision" "$contract"
printf '%s\n' 'Public verification complete; no package, admission or deployment'
