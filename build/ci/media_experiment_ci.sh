#!/bin/sh
# Verificación pública experimental, independiente del canal productivo.
set -eu

usage() {
    printf '%s\n' 'Usage: media_experiment_ci.sh BASE HEAD --restore | --existing ABSOLUTE_BRS_ROOT' >&2
    exit 2
}
[ "$#" -ge 3 ] || usage
case "$3" in
    --restore) [ "$#" -eq 3 ] || usage ;;
    --existing)
        [ "$#" -eq 4 ] || usage
        case "$4" in /*) ;; *) usage ;; esac ;;
    *) usage ;;
esac
[ "$(uname -s)" = Linux ] || usage

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE NODE_OPTIONS NODE_PATH
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0

exact_commit() {
    case "$1" in ''|*[!0-9a-f]*) return 1 ;; esac
    [ "${#1}" -eq 40 ] && [ "$1" != 0000000000000000000000000000000000000000 ] &&
        [ "$(git -c protocol.allow=never cat-file -t "$1" 2>/dev/null)" = commit ]
}
if ! exact_commit "$1" || ! exact_commit "$2" ||
    [ "$(git rev-parse --verify HEAD)" != "$2" ] ||
    [ "$(git rev-parse --is-shallow-repository)" != false ]; then
    printf '%s\n' 'Expected exact experimental review commits and checkout' >&2
    exit 2
fi
base=$(git -c protocol.allow=never merge-base --all "$1" "$2")
if ! exact_commit "$base" || [ "$base" = "$2" ]; then
    printf '%s\n' 'Expected a unique experimental review delta' >&2
    exit 2
fi
checkout_status=$(git status --porcelain=v1 --untracked-files=all)
[ -z "$checkout_status" ] ||
    { printf '%s\n' 'Expected a clean experimental checkout' >&2; exit 2; }

git diff --check "$base..$2"
git fsck --strict --no-dangling
python3 -B .agents/tools/git_gate.py "$base..$2"
python3 -B -m unittest discover -s tests/ci -p 'test_media_experiment*.py'

for tool in node ffmpeg ffprobe; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        printf 'Missing experimental tool: %s\n' "$tool" >&2
        exit 127
    fi
done
node=$(command -v node)
[ "$("$node" --version)" = v22.16.0 ] ||
    { printf '%s\n' 'Expected Node 22.16.0' >&2; exit 2; }
node_dir=$(CDPATH='' cd "$(dirname "$node")" && pwd -P)
PATH=$node_dir:$PATH
export PATH
ffmpeg -version
ffprobe -version

work=$(mktemp -d "${TMPDIR:-/tmp}/xpr-media-experiment.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/expected" "$work/home"
for file in package.json package-lock.json; do
    git cat-file blob "$2:build/toolchain/brs/$file" > "$work/expected/$file"
done
python3 -B - "$work/expected/package-lock.json" <<'PYTHON'
import json
from pathlib import Path
import sys

lock = json.loads(Path(sys.argv[1]).read_bytes())
for name, entry in lock["packages"].items():
    if name and (not entry.get("resolved", "").startswith("https://registry.npmjs.org/")
                 or not entry.get("integrity", "").startswith("sha512-")):
        raise SystemExit(f"Unpinned or non-registry dependency: {name}")
if lock["packages"]["node_modules/brs"]["version"] != "0.45.0":
    raise SystemExit("Expected the locked brs 0.45.0")
PYTHON

if [ "$3" = --restore ]; then
    tools=$work/brs
    mkdir "$tools"
    cp "$work/expected/"*.json "$tools/"
    : > "$work/user.npmrc"
    : > "$work/global.npmrc"
    npm=$node_dir/npm
    [ -f "$npm" ] &&
        [ "$(env -i PATH="$PATH" HOME="$work/home" "$npm" --version)" = 10.9.2 ] ||
        { printf '%s\n' 'Expected npm 10.9.2' >&2; exit 2; }
    (
        cd "$tools"
        env -i PATH="$PATH" HOME="$work/home" TMPDIR="$work" \
            "$npm" ci --ignore-scripts --engine-strict --no-audit --no-fund \
            --registry=https://registry.npmjs.org/ --cache "$work/cache" \
            --userconfig "$work/user.npmrc" --globalconfig "$work/global.npmrc"
    )
else
    tools=$(CDPATH='' cd "$4" && pwd -P)
fi
for file in package.json package-lock.json; do
    cmp "$work/expected/$file" "$tools/$file"
done
python3 -B -c 'import json,sys
from pathlib import Path
if json.loads(Path(sys.argv[1]).read_bytes())["version"] != "0.45.0":
    raise SystemExit("Expected installed brs 0.45.0")' "$tools/node_modules/brs/package.json"
sh build/ci/media_experiment_verify.sh "$tools/node_modules/.bin/brs"
printf '%s\n' 'Experimental Linux host verification complete; hardware and Roku NOT_RUN'
