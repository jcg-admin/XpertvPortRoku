#!/bin/sh
# Prepara fuentes y empaqueta sólo con ambas autorizaciones verificadas.
set -eu

usage() {
    printf '%s\n' 'Usage: sh build/roku/plan_package.sh plan FULL_COMMIT' \
        '       sh build/roku/plan_package.sh check-plan FULL_COMMIT CONTRACT_JSON' \
        '       sh build/roku/plan_package.sh check-authority FULL_COMMIT EVIDENCE_JSON' \
        '       sh build/roku/plan_package.sh package FULL_COMMIT EVIDENCE_JSON AUTH_JSON AUTH_SHA256 OUTPUT' >&2
    exit 2
}

case "${1-}" in
    plan) [ "$#" -eq 2 ] || usage ;;
    check-authority|check-plan) [ "$#" -eq 3 ] || usage ;;
    package) [ "$#" -eq 6 ] || usage ;;
    *) usage ;;
esac
mode=$1
revision=$2
case "$revision" in
    *[!0123456789abcdef]*|'') usage ;;
esac
[ "${#revision}" -eq 40 ] || usage
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG GIT_CONFIG_COUNT \
    GIT_CONFIG_PARAMETERS GIT_NAMESPACE GIT_COMMON_DIR
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0
kind=$(git -C "$root" -c protocol.allow=never cat-file -t "$revision" 2>/dev/null) || kind=
resolved=$(git -C "$root" -c protocol.allow=never rev-parse --verify "$revision^{commit}" 2>/dev/null) || resolved=
if [ "$kind" != commit ] || [ "$resolved" != "$revision" ]; then
    printf '%s\n' 'Expected the exact local Git commit' >&2
    exit 2
fi

python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
if [ "$mode" = check-authority ]; then
    exec "$python" -B "$root/build/roku/verify_qualification_gate.py" "$3" \
        --revision "$revision" --action packaging
fi
if [ "$mode" = package ]; then
    if gate_result=$("$python" -B "$root/build/roku/verify_qualification_gate.py" "$3" \
        --revision "$revision" --action packaging --package-authorization-sha256 "$5"); then
        printf '%s\n' "$gate_result" >&2
    else
        status=$?
        printf '%s\n' "$gate_result"
        exit "$status"
    fi
fi

temp_root=${TMPDIR:-/tmp}
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) temp_root=$(cygpath -au -- "$temp_root") ;;
esac
work=$(mktemp -d "$temp_root/xpr-roku-package-plan.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
"$python" -B "$root/build/roku/prepare_sources.py" --revision "$revision" \
    --proof "$work/receipt.json" "$work/source"
if [ "$mode" = plan ]; then
    cat "$work/receipt.json"
elif [ "$mode" = check-plan ]; then
    "$python" -B "$root/build/declarative/package_channel.py" "$work/source" \
        --revision "$revision" --check-plan "$3"
else
    "$python" -B "$root/build/declarative/package_channel.py" "$work/source" "$6" "$4" \
        --authorization-sha256 "$5" --revision "$revision" --profile owned-roku --gate-evidence "$3"
fi
