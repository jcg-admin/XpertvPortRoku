#!/bin/sh
# Sólo orquesta los preflight de fuentes existentes.
set -eu

root=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd -P)
python=${PYTHON:-python3}

"$python" -B "$root/.agents/tools/verify.py" --check structure
exec "$python" -B "$root/build/desktop/crossbuild.py"
