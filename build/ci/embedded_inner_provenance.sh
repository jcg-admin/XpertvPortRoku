#!/bin/sh
# Verificación histórica de la biblioteca, sin escribir ni conferir autorización.
set -eu

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
script=$root/build/roku/embedded_inner_provenance.py
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) script=$(cygpath -am -- "$script") ;;
esac

exec "$python" -B -E -s "$script" "$@"
