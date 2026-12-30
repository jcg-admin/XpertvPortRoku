#!/bin/sh
# Verificación offline independiente del canal y de su Quality Gate.
set -eu
repo=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
if [ "$#" != 1 ]; then
    printf '%s\n' 'Usage: sh build/ci/media_experiment_verify.sh ABSOLUTE_BRS' >&2
    exit 2
fi
case "$1" in
    /*) XPR_BRS=$1 ;;
    *) printf '%s\n' 'Expected an absolute BrightScript interpreter path' >&2; exit 2 ;;
esac
if [ "$(uname -s)" != Linux ] || [ ! -x "$XPR_BRS" ]; then
    printf '%s\n' 'Expected Linux and an executable BrightScript interpreter' >&2
    exit 2
fi
command -v ffmpeg >/dev/null
command -v ffprobe >/dev/null
export XPR_BRS
cd "$repo"
python3 -B -m unittest discover -s research/media -p 'test*.py'
python3 -B -m unittest discover -s .agents/tools/tests -p test_modular_backlog.py
sh research/media/scenegraph/run_lifecycle.sh "$XPR_BRS"
PYTHONPATH="$repo/research/media" python3 -B -m unittest discover \
    -s research/media/engine -p 'test*.py'
