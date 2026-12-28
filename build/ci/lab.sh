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
case "$output" in /*|[A-Za-z]:/*) ;; *) usage ;; esac
case "$output" in */|*/.|*/..) usage ;; esac

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
name=$(basename "$output")
parent=$(CDPATH='' cd "$(dirname "$output")" && pwd -P) ||
    deny 'Use an existing directory for private LAB custody'
case "$parent/" in
    "$root/"*) deny 'Keep private LAB custody outside the checkout' ;;
esac
# En Windows un alias que sólo cambia mayúsculas comparte el mismo directorio.
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*)
        parent_fold=$(printf '%s' "$parent/" | LC_ALL=C tr '[:upper:]' '[:lower:]')
        root_fold=$(printf '%s' "$root/" | LC_ALL=C tr '[:upper:]' '[:lower:]')
        case "$parent_fold" in
            "$root_fold"*) deny 'Keep private LAB custody outside the checkout' ;;
        esac
        ;;
esac
output=$parent/$name
if [ -e "$output" ] || [ -L "$output" ]; then
    deny 'Use a new private LAB output path'
fi

recipe=$root/build/roku/plan_package.sh
python=${PYTHON:-python3}
if report=$(sh "$recipe" check-authority "$revision" "$evidence"); then
    :
else
    status=$?
    printf '%s\n' "$report"
    exit "$status"
fi
if report=$("$python" -B "$root/build/roku/verify_qualification_gate.py" "$evidence" \
        --revision "$revision" --action supervised_lab); then
    :
else
    status=$?
    printf '%s\n' "$report"
    exit "$status"
fi

# La receta comprueba el SHA adjudicado y vuelve a verificar el Gate.
exec sh "$recipe" package "$revision" "$evidence" "$contract" "$digest" "$output"
