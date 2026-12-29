#!/bin/sh
# Ejecuta la versión fijada; no descarga ni instala herramientas.
set -eu

root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
usage() {
    printf '%s\n' 'Usage: sh build/ci/lint.sh [SHELLCHECK_EXECUTABLE | --archive-root DIRECTORY]' >&2
    exit 2
}

if [ "${1-}" = --archive-root ]; then
    [ "$#" -eq 2 ] || usage
    if [ "$(uname -sm)" != 'Linux x86_64' ]; then
        printf '%s\n' 'The pinned ShellCheck archive requires Linux x86_64' >&2
        exit 2
    fi
    python=$(sh "$root/build/ci/python_path.sh" "${PYTHON:-python3}")
    release=shellcheck-v0.11.0
    asset=$release.linux.x86_64.tar.xz
    if [ ! -f "$2/$asset" ] || [ -L "$2/$asset" ]; then
        printf '%s\n' 'Expected the pinned ShellCheck archive as a regular file' >&2
        exit 2
    fi
    work=$(mktemp -d "${TMPDIR:-/tmp}/xpr-shellcheck.XXXXXX")
    trap 'rm -rf "$work"' 0
    trap 'exit 1' HUP INT TERM
    # Se consume la misma copia privada a la que se aplicó la huella.
    cp -- "$2/$asset" "$work/$asset"
    "$python" -B "$root/build/toolchain/verify_archive.py" "$root/build/ci/shellcheck-linux.sha256" \
        --algorithm sha256 --artifact-root "$work"
    tool=$work/shellcheck
    "$python" -B - "$work/$asset" "$release/shellcheck" "$tool" <<'PYTHON'
from pathlib import Path
from shutil import copyfileobj
import sys
from tarfile import open as open_archive

path, member_name, output = sys.argv[1:]
with open_archive(path, "r:xz") as archive:
    members = [entry for entry in archive if entry.name == member_name]
    if len(members) != 1 or not members[0].isfile() or not (members[0].mode & 0o111):
        raise SystemExit(f"Expected one regular executable archive member: {member_name}")
    with archive.extractfile(members[0]) as source, Path(output).open("xb") as target:
        copyfileobj(source, target)
PYTHON
    chmod 700 "$tool"
else
    [ "$#" -le 1 ] || usage
    tool=${1:-shellcheck}
fi

version=$("$tool" --version)
if ! printf '%s\n' "$version" | grep -Fx 'version: 0.11.0' >/dev/null; then
    printf '%s\n' 'Expected ShellCheck 0.11.0' >&2
    exit 2
fi
"$tool" --norc -s sh "$root/build/ci/verify.sh" "$root/build/ci/lab.sh" \
    "$root/build/ci/lint.sh" "$root/build/ci/python_path.sh" \
    "$root/build/ci/branch_flow.sh" "$root/build/ci/verify_event.sh" \
    "$root/build/ci/release.sh" "$root/build/ci/roku_verify.sh" "$root/build/roku/plan_package.sh" \
    "$root/build/ci/media_experiment_ci.sh" "$root/build/ci/media_experiment_verify.sh" \
    "$root/research/media/scenegraph/run_lifecycle.sh"
