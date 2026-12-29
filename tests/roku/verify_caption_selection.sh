#!/bin/sh
# Fixture aislado; no carga XML ni solicita recursos del proveedor.
set -eu
[ "$#" -eq 1 ] || exit 2
case "$1" in /*|[A-Za-z]:/*) ;; *) exit 2 ;; esac
base=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
node=${XPR_NODE_EXE:-$(command -v node)}
[ "$("$node" --version)" = v22.16.0 ] || exit 2
"$node" "$base/build/roku-only/node/run_caption_roster.mjs" "$base/xupertv-lib/src" "$1" green
