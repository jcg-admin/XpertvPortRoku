#!/bin/sh
# Construye sólo con admisiones verificadas en custodia privada POSIX.
set -eu

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
script=$root/build/roku/embedded_host_build.py
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) script=$(cygpath -am -- "$script") ;;
esac

umask 077
exec "$python" -B -E -s "$script" "$@"
