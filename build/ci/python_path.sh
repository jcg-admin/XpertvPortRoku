#!/bin/sh
# Normaliza la ruta del intérprete para que el shell pueda ejecutarlo.
set -eu

[ "$#" -eq 1 ] || exit 2
python=$1
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*)
        case "$python" in
            [A-Za-z]:/*|[A-Za-z]:\\*)
                # La ejecución del programa usa una ruta del shell, no una
                # cadena nativa con separadores que POSIX no interpreta.
                python=$(cygpath -au -- "$python") ||
                    { printf '%s\n' 'Cannot convert the native Python executable path' >&2; exit 2; }
                ;;
            [A-Za-z]:*)
                printf '%s\n' 'Use an absolute Python path, not a drive-relative path' >&2
                exit 2
                ;;
        esac
        ;;
esac
[ -n "$python" ] || { printf '%s\n' 'Python executable path is empty' >&2; exit 2; }
printf '%s\n' "$python"
