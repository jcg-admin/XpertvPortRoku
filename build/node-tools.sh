#!/usr/bin/env bash
# Instalar en un directorio nuevo, sin alterar herramientas compartidas.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/toolchain" && pwd)
dest=${1:?Indicar un directorio nuevo}
mkdir "$dest"
export npm_config_cache="$(cd "$dest" && pwd)/.cache"
for item in bsc:.roku-tools brs:.xpr; do
    folder="$dest/${item#*:}"
    mkdir "$folder"
    cp "$root/${item%:*}"/package{,-lock}.json "$folder"
    (cd "$folder" && npm ci --ignore-scripts --no-audit --no-fund &&
     npm ls --all --json > installed.json &&
     "node_modules/.bin/${item%:*}" --version)
done
