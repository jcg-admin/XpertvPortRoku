#!/bin/sh
# Fixture aislado; no carga XML ni solicita recursos del proveedor.
set -eu
[ "$#" -eq 1 ] || exit 2
case "$1" in /*) ;; *) exit 2 ;; esac
[ -x "$1" ] || exit 2
base=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'title=Caption Selection Fixture\nmajor_version=1\n' >"$work/manifest"
"$1" -r "$work" "$base/tests/roku/check_value.brs" \
    "$base/xupertv-lib/src/source/ChannelUtilities.brs" \
    "$base/xupertv-lib/src/components/VideoPlayer/subtitles/CaptionTrackSelection.brs" \
    "$base/tests/roku/CaptionRosterShapeTests.brs" >"$work/results"
cat "$work/results"
test "$(grep -c '^PASS ' "$work/results")" -eq 15
! grep -q '^FAIL ' "$work/results"
grep -Eq '^FAILURES= *0$' "$work/results"
