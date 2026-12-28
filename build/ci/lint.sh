#!/bin/sh
# Ejecuta la versión fijada; no descarga ni instala herramientas.
set -eu

if [ "$#" -gt 1 ]; then
    printf '%s\n' 'Usage: sh build/ci/lint.sh [SHELLCHECK_EXECUTABLE]' >&2
    exit 2
fi
tool=${1:-shellcheck}
version=$("$tool" --version)
if ! printf '%s\n' "$version" | grep -Fx 'version: 0.11.0' >/dev/null; then
    printf '%s\n' 'Expected ShellCheck 0.11.0' >&2
    exit 2
fi
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
exec "$tool" --norc -s sh "$root/build/ci/verify.sh" "$root/build/ci/lab.sh" \
    "$root/build/ci/lint.sh" "$root/build/ci/python_path.sh" "$root/build/roku/plan_package.sh"
