#!/bin/sh
# Construcción técnica privada; no adjudica ni instala el producto.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
script=$root/build/roku/embedded_technical_build.py
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) printf '%s\n' 'Se requiere custodia POSIX privada' >&2; exit 2 ;;
esac
umask 077
exec "$python" -B -E -s "$script" "$@"
