#!/bin/sh
set -eu
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'title=Engine Lifecycle Fixture\nmajor_version=1\n' > "$work/manifest"
"$1" -r "$work" "$here/EngineLifecycle.brs" "$here/EngineLifecycleTests.brs" >"$work/result"
cat "$work/result"
test "$(grep -c '^PASS ' "$work/result")" -eq 26
! grep -q '^FAIL ' "$work/result"
