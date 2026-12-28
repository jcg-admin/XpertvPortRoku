#!/bin/sh
# Construcción privada adjudicada; no instala, ejecuta, publica ni sube archivos.
set -eu

usage() {
    printf '%s\n' 'Usage: sh build/ci/lab.sh FULL_COMMIT EVIDENCE_JSON AUTH_JSON AUTH_SHA256 ABSOLUTE_OUTPUT' >&2
    exit 2
}

deny() {
    printf '%s\n' "$1" >&2
    exit 2
}

[ "$#" -eq 5 ] || usage
[ "${XPR_EXECUTION_LANE:-}" = private ] ||
    deny 'Select the supervised private execution lane explicitly'
umask 077

revision=$1
evidence=$2
contract=$3
digest=$4
output=$5
case "$revision" in *[!0123456789abcdef]*|'') usage ;; esac
case "$digest" in *[!0123456789abcdef]*|'') usage ;; esac
[ "${#revision}" -eq 40 ] && [ "${#digest}" -eq 64 ] || usage
native_document() {
    # Las rutas relativas ordinarias conservan el directorio de invocación.
    case "$1" in
        ''|//*|\\\\*|[A-Za-z]:) return 1 ;;
        [A-Za-z]:/*|[A-Za-z]:\\*) ;;
        [A-Za-z]:*) return 1 ;;
    esac
    cygpath -am -- "$1"
}

windows_shell=false
case $(uname -s) in MINGW*|MSYS*|CYGWIN*) windows_shell=true ;; esac
case "$output" in */|*\\|*/.|*/..|*\\.|*\\..) usage ;; esac
if [ "$windows_shell" = true ]; then
    case "$output" in
        //*|\\\\*) usage ;;
        /*|[A-Za-z]:/*|[A-Za-z]:\\*) ;;
        *) usage ;;
    esac
    command -v cygpath >/dev/null 2>&1 || deny 'Git Bash path conversion requires cygpath'
    output=$(cygpath -au -- "$output") || deny 'Cannot convert Windows LAB output path'
fi
case "$output" in /*) ;; *) usage ;; esac

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
name=$(basename "$output")
parent=$(CDPATH='' cd "$(dirname "$output")" && pwd -P) ||
    deny 'Use an existing directory for private LAB custody'
case "$parent/" in
    "$root/"*) deny 'Keep private LAB custody outside the checkout' ;;
esac
# En Windows un alias que sólo cambia mayúsculas comparte el mismo directorio.
if [ "$windows_shell" = true ]; then
    parent_fold=$(printf '%s' "$parent/" | LC_ALL=C tr '[:upper:]' '[:lower:]')
    root_fold=$(printf '%s' "$root/" | LC_ALL=C tr '[:upper:]' '[:lower:]')
    case "$parent_fold" in
        "$root_fold"*) deny 'Keep private LAB custody outside the checkout' ;;
    esac
fi
output=$parent/$name
if [ -e "$output" ] || [ -L "$output" ]; then
    deny 'Use a new private LAB output path'
fi

recipe=$root/build/roku/plan_package.sh
python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
gate=$root/build/roku/verify_qualification_gate.py
if [ "$windows_shell" = true ]; then
    # Las rutas para intérpretes nativos no dependen de heurísticas de MSYS.
    evidence=$(native_document "$evidence") || deny 'Cannot convert Windows evidence path'
    contract=$(native_document "$contract") || deny 'Cannot convert Windows authorization path'
    output=$(cygpath -am -- "$output") || deny 'Cannot convert Windows custody path'
    gate=$(cygpath -am -- "$gate") || deny 'Cannot convert Windows Gate script path'
    PYTHON=$python
    export PYTHON
    unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
fi
if report=$(sh "$recipe" check-authority "$revision" "$evidence"); then
    :
else
    status=$?
    printf '%s\n' "$report"
    exit "$status"
fi
if report=$("$python" -B "$gate" "$evidence" \
        --revision "$revision" --action supervised_lab); then
    :
else
    status=$?
    printf '%s\n' "$report"
    exit "$status"
fi

# La receta comprueba el SHA adjudicado y vuelve a verificar el Gate.
exec sh "$recipe" package "$revision" "$evidence" "$contract" "$digest" "$output"
