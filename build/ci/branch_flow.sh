#!/bin/sh
# Operación explícita del flujo Git: plan sin escribir; apply sin forzar.
set -eu
set -f

usage() {
    printf '%s\n' 'Usage: sh build/ci/branch_flow.sh plan|check-transport|apply BRANCH FULL_COMMIT' \
        '       sh build/ci/branch_flow.sh pr WORK_BRANCH FULL_COMMIT TITLE' \
        '       sh build/ci/branch_flow.sh pr-audit WORK_BRANCH FULL_HEAD FULL_BASE PR_NUMBER' \
        '       sh build/ci/branch_flow.sh pr-merge WORK_BRANCH FULL_HEAD FULL_BASE PR_NUMBER REVIEWER RULESET [--apply]' >&2
    exit 2
}

[ "$#" -ge 3 ] || usage
action=$1
branch=$2
head=$3
case "$head" in ''|*[!0-9a-f]*) usage ;; esac
[ "${#head}" -eq 40 ] || usage
case "$action" in
    plan|check-transport|apply) [ "$#" -eq 3 ] || usage ;;
    pr) [ "$#" -eq 4 ] || usage ;;
    pr-audit) [ "$#" -eq 5 ] || usage ;;
    pr-merge)
        [ "$#" -eq 7 ] || { [ "$#" -eq 8 ] && [ "$8" = "--apply" ]; } || usage ;;
    *) usage ;;
esac

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE \
    XPR_BRANCH_FLOW XPR_FLOW_EXPECTED
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0

python=$(sh build/ci/python_path.sh "${PYTHON:-python3}")
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
helper=.agents/tools/branch_flow.py
if [ "$action" = pr-merge ]; then
    exec "$python" -B "$helper" "$@"
fi
if [ "$action" = pr-audit ]; then
    exec "$python" -B "$helper" pr-audit "$branch" "$head" "$4" "$5"
fi
if [ "$action" = pr ]; then
    exec "$python" -B "$helper" pr "$branch" "$head" "$4"
fi
if [ "$action" = check-transport ]; then
    # Protege también las consultas de planificación que usan Git.
    unset GIT_TRACE GIT_TRACE_PACKET GIT_TRACE_CURL GIT_CURL_VERBOSE \
        GIT_TRACE2 GIT_TRACE2_EVENT GIT_TRACE2_PERF
    GIT_ASKPASS=/bin/false GCM_INTERACTIVE=never
    export GIT_ASKPASS GCM_INTERACTIVE
    if ! plan=$("$python" -B "$helper" plan "$branch" "$head" 2>/dev/null); then
        printf '%s\n' 'TRANSPORT_UNVERIFIED; plan or Git transport not verified; no ref updated' >&2
        exit 1
    fi
else
    plan=$("$python" -B "$helper" plan "$branch" "$head")
fi
# La salida del verificador contiene exclusivamente dos OID completos.
# shellcheck disable=SC2086
set -- $plan
[ "$#" -eq 2 ] || usage
base=$1
previous=$2
printf 'branch=%s\nhead=%s\nverification_base=%s\nremote_before=%s\n' \
    "$branch" "$head" "$base" "$previous"
if [ "$action" = plan ]; then
    printf '%s\n' 'READY; no remote write'
    exit 0
fi
if [ "$action" = check-transport ]; then
    # Conserva el mismo plan y hook G02; la simulación no actualiza refs.
    # No se conserva ni se imprime la salida de los gestores de credenciales.
    if XPR_BRANCH_FLOW=apply XPR_FLOW_EXPECTED="$previous" \
        git -c push.followTags=false -c push.recurseSubmodules=no \
        push --dry-run --porcelain origin "$head:refs/heads/$branch" >/dev/null 2>&1; then
        printf '%s\n' 'TRANSPORT_DRY_RUN_PASS; no ref updated; hosted controls not evaluated'
        exit 0
    fi
    printf '%s\n' 'TRANSPORT_UNVERIFIED; no ref updated; check the Git credential manager and connectivity' >&2
    exit 1
fi
# El plan y el hook ya verifican la genealogía, publicación y Git Gate.
# El PR ejecuta CI hospedada; nunca se promociona una rama sólo por publicar.
case "${XPR_LOCAL_CI:-preflight}" in
    preflight|full) ;;
    *) printf '%s\n' 'Unsupported local CI mode' >&2; exit 2 ;;
esac
case "$branch" in
    feature/experimental-*|fix/experimental-*|refactor/experimental-*|docs/experimental-*|qa/experimental-*|develop|test)
        XPR_CI_PROFILE=full XPR_EXECUTION_LANE=public sh build/ci/verify.sh "$base" ;;
    *)
        if [ "${XPR_LOCAL_CI:-preflight}" = full ]; then
            XPR_CI_PROFILE=full XPR_EXECUTION_LANE=public sh build/ci/verify.sh "$base"
        else
            printf '%s\n' 'Source preflight verified; hosted PR CI required for merge'
        fi ;;
esac
# Sólo la receta explícita habilita este destino en el hook. Git compara
# también el OID anterior anunciado; no se utiliza force ni --no-verify.
XPR_BRANCH_FLOW=apply XPR_FLOW_EXPECTED="$previous" \
    git -c push.followTags=false -c push.recurseSubmodules=no \
    push --porcelain origin "$head:refs/heads/$branch"
observed=$("$python" -B "$helper" confirm "$branch" "$head")
[ "$observed" = "$head" ] || exit 1
printf 'remote_after=%s\nPUBLISHED; source only\n' "$observed"
