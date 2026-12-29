#!/bin/sh
# Traduce el evento push a un intervalo verificable del mismo checkout.
set -eu
[ "$#" -eq 2 ] || exit 2
ref=$1
base=$2
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"
case "$ref" in
    refs/heads/develop|refs/heads/test|refs/heads/main|refs/heads/xpr-coord-operational-milestone) ;;
    *) printf '%s\n' 'Unsupported verification branch' >&2; exit 2 ;;
esac
if [ "$base" = 0000000000000000000000000000000000000000 ]; then
    case "$ref" in
        refs/heads/develop|refs/heads/test) ;;
        *) printf '%s\n' 'Branch creation is not supported for this ref' >&2; exit 2 ;;
    esac
    python=$(sh build/ci/python_path.sh "${PYTHON:-python3}")
    base=$("$python" -B .agents/tools/branch_flow.py anchor)
fi
case "$ref" in
    refs/heads/develop) ;;
    *) export XPR_CI_PROFILE=full ;;
esac
exec sh build/ci/verify.sh "$base"
