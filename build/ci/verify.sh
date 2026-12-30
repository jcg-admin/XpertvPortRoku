#!/bin/sh
# Verificación pública: sólo fuentes y pruebas sintéticas, sin empaquetar.
set -eu

if [ "$#" -gt 2 ]; then
    printf '%s\n' 'Usage: sh build/ci/verify.sh [BASE_REVISION [REVIEW_HEAD]]' >&2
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
exact_commit() {
    case "$1" in ''|*[!0-9a-f]*) return 1 ;; esac
    [ "${#1}" -eq 40 ] &&
        [ "$(git -c protocol.allow=never cat-file -t "$1" 2>/dev/null)" = commit ]
}

if [ "$#" -eq 2 ]; then
    if ! exact_commit "$2" || [ "$head" != "$2" ]; then
        printf '%s\n' 'The checkout does not match the exact review head' >&2
        exit 2
    fi
    if ! exact_commit "$base" ||
        [ "$(git rev-parse --is-shallow-repository)" != false ]; then
        printf '%s\n' 'Expected an exact review base and complete local history' >&2
        exit 2
    fi
    # Se verifica el delta de autoría, no un resultado de integración.
    if ! common=$(git -c protocol.allow=never merge-base --all "$base" "$head") ||
        ! exact_commit "$common"; then
        printf '%s\n' 'Expected a unique common base for the review' >&2
        exit 2
    fi
    base=$common
fi
if ! exact_commit "$base" || [ "$base" = "$head" ] ||
    ! git -c protocol.allow=never merge-base --is-ancestor "$base" "$head"; then
    printf '%s\n' 'Expected an exact Git integration base ancestral to HEAD' >&2
    exit 2
fi
if ! checkout_status=$(git status --porcelain=v1 --untracked-files=all); then
    printf '%s\n' 'Cannot verify checkout cleanliness' >&2
    exit 2
fi
if [ -n "$checkout_status" ]; then
    printf '%s\n' 'Expected a clean checkout for public verification' >&2
    exit 2
fi

python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
git diff --check "$base..$head"
git fsck --strict --no-dangling
"$python" -B .agents/tools/git_gate.py "$base..$head"
case "${XPR_CI_PROFILE:-full}" in
    documentation)
        "$python" -B build/ci/verification_scope.py --base "$base" --head "$head" \
            --target "${XPR_CI_TARGET:-}" --check-documents
        "$python" -B .agents/tools/verify.py --check structure --check resources
        printf '%s\n' 'Documentation verification complete; product tests NOT_RUN'
        exit 0
        ;;
    full) ;;
    *) printf '%s\n' 'Unsupported CI profile' >&2; exit 2 ;;
esac
"$python" -B -m unittest discover -s .agents/tools/tests -p "test_git*.py"
"$python" -B -m unittest discover -s .agents/tools/tests -p test_integrate_bundles.py
"$python" -B -m unittest discover -s .agents/tools/tests -p test_integrate_bundles_publish.py
"$python" -B -m unittest discover -s .agents/tools/tests -p test_dot_reception_publication.py
"$python" -B -m unittest discover -s .agents/tools/tests -p "test_workflow_recovery*.py"
"$python" -B -m unittest discover -s .agents/tools/tests -p test_publication.py
"$python" -B .agents/tools/verify.py --check structure --check resources
"$python" -B -m unittest discover -s tests/ci
"$python" -B -m unittest discover -s build/ci -p "test_github_app*.py"
"$python" -B -m unittest discover -s .agents/tools -p test_project_management_text_continuation.py
"$python" -B -m unittest discover -s .agents/tools/tests -p test_successor_review_candidate.py
"$python" -B -m unittest discover -s tests/toolchain -p test_environment_profiles.py
"$python" -B -m unittest discover -s tests/toolchain -p test_windows_node_restore.py
"$python" -B -m unittest discover -s build/roku
"$python" -B -m unittest discover -s build/declarative -p test_package_cli_gate.py

# El contrato público de propuesta es la fuente de verdad para el corte LAB.
contract=.agents/workspace/build-engineering/runs/coord-roku-lab-preflight/corrected-source/first-construction-for-review.json
registry=doc/project-management/planning/quality/roku-lab-builds.json
temp_root=${TMPDIR:-/tmp}
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) temp_root=$(cygpath -au -- "$temp_root") ;;
esac
work=$(mktemp -d "$temp_root/xpr-public-verification.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
materialized="$work/contract.json"
git -c protocol.allow=never cat-file blob "$head:$contract" > "$materialized"
revision=$("$python" -B -c 'from hashlib import sha256
import json
from pathlib import Path
import sys
contract, registry, materialized = map(Path, sys.argv[1:])
records = json.loads(registry.read_bytes())["builds"]
proposals = [r["alternative_for_review"] for r in records if r["id"] == "XPR-ROKU-LAB-0001"]
raw = materialized.read_bytes()
if len(proposals) != 1 or Path(proposals[0]["contract"]) != contract:
    raise SystemExit("Lab contract is not uniquely registered")
proposal = proposals[0]
if sha256(raw).hexdigest() != proposal["contract_sha256"]:
    raise SystemExit("Lab contract SHA-256 differs from the registered bytes")
revision = json.loads(raw)["revision"]
if revision != proposal["revision"]:
    raise SystemExit("Lab contract revision differs from the registered revision")
print(revision)' "$contract" "$registry" "$materialized")
sh build/roku/plan_package.sh check-plan "$revision" "$materialized"
printf '%s\n' 'Public verification complete; no package, admission or deployment'
