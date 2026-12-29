#!/bin/sh
# Ejercicios sin red sobre el mismo expediente aprobado.
set -eu
[ "$#" -eq 3 ] || exit 2
bundle=$1 manifest=$2 manifest_digest=$3
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
fields=$(python3 -I -B build/ci/reviewed_bundle_manifest.py read "$manifest" "$manifest_digest")
# Los campos se validan en el lector confiable.
# shellcheck disable=SC2086
set -- $fields
[ "$#" -eq 5 ] || exit 2
base=$2 head=$3
zero=0000000000000000000000000000000000000000
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
before=$(git show-ref --head)
receive() { sh build/ci/import_reviewed_git_bundle.sh "$@"; }
receive "$bundle" "$manifest" "$manifest_digest" "$zero" "$work/first" >"$work/first.log"
grep -q 'state=READY_NEW_TARGET' "$work/first.log"
rm -rf "$work/first"
# Reinicio previo a una publicación: el manifiesto y el bundle no dependen del estado temporal.
receive "$bundle" "$manifest" "$manifest_digest" "$zero" "$work/retry" >"$work/retry.log"
cmp "$work/first.log" "$work/retry.log"
[ "$(git -C "$work/retry/repository" cat-file -t "$head")" = commit ]
[ -z "$(git -C "$work/retry/repository" for-each-ref)" ]

receive "$bundle" "$manifest" "$manifest_digest" "$head" >"$work/duplicate.log"
grep -q 'state=ALREADY_AT_REVIEWED_HEAD' "$work/duplicate.log"
reject() {
    if receive "$@" "$work/denied" >"$work/denied.log" 2>"$work/reason.log"; then
        echo 'Unexpected reviewed intake acceptance' >&2
        exit 1
    fi
    [ ! -s "$work/denied.log" ] && [ ! -e "$work/denied" ]
}
reject "$bundle" "$manifest" "$manifest_digest" "$base"
grep -q 'Existing target differs' "$work/reason.log"
cp "$bundle" "$work/tampered.bundle"
printf 'x' >> "$work/tampered.bundle"
reject "$work/tampered.bundle" "$manifest" "$manifest_digest" "$zero"
grep -q 'Bundle SHA-256 differs' "$work/reason.log"
[ "$(git show-ref --head)" = "$before" ]
printf '%s\n' 'PASS reviewed intake, lost worktree retry, duplicate, divergence and tamper'
