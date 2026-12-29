#!/bin/sh
# Sólo verifica insumos y evidencia; no crea un ZIP ni un destino de entrega.
set -eu

if [ "$#" -ne 6 ]; then
    printf '%s\n' 'Usage: embedded_outer_readiness.sh FULL_COMMIT OUTER_CONTRACT SOURCE_PLAN GATE_EVIDENCE INNER_ZIP INNER_RECEIPT' >&2
    exit 2
fi
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0
python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
exec "$python" -B -E -s "$root/build/roku/embedded_outer_readiness.py" "$@"
