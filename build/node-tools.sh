#!/usr/bin/env bash
# Instalar en un directorio nuevo, sin alterar herramientas compartidas.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/toolchain" && pwd)
dest=${1:?Indicar un directorio nuevo}
if [[ ${2:-} = --offline ]]; then
    [[ $# = 6 && ( $3 = brs || $3 = bsc ) ]] || {
        echo "Uso: $0 destino --offline brs|bsc insumos adjudicacion sha256" >&2
        exit 2
    }
    exec python3 -B "$root/../../research/worker03/inc-0003/provisioning.py" \
        install "$3" "$4" --dest "$dest" --approval "$5" \
        --approval-sha256 "$6"
fi
[[ $# = 1 ]] || { echo "Uso: $0 destino [--offline ...]" >&2; exit 2; }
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
