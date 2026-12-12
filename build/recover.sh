#!/usr/bin/env bash
# Recuperar un candidato con las huellas publicadas en este checkout.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
revision=${1:?Indicar SHA completo}
profile=${2:-optimized}
mode=${3:-build}
[[ $# -le 3 && $mode =~ ^(build|prepare)$ ]] || exit 2
[[ $revision =~ ^[a-f0-9]{40}$ && $profile =~ ^(optimized|diagnostic)$ ]] || exit 2
id=$revision-$profile
expected="$root/build/manifests/$id/checksums.sha256"
test -s "$expected"
source "$root/build/env.sh"
export BSC="${BSC:-$root/../.roku-tools/node_modules/.bin/bsc}"
base=$(mktemp -d)
echo "Directorio de recuperación $base"
git -C "$root" cat-file -e "$revision^{commit}"
git -c core.autocrlf=false clone -q --no-local --no-hardlinks --no-checkout "$root" "$base/source"
cd "$base/source"
git config core.autocrlf false
git remote remove origin
git checkout -q --detach "$revision"
[[ $(git rev-parse HEAD) = "$revision" && -z $(git status --porcelain) ]]
if [[ $mode = prepare ]]; then
    echo "Fuentes recuperadas; construcción no ejecutada"
    exit 0
fi
python3 -B build/candidates.py --profile "$profile" --output "$base/$id"
python3 -B build/contracts.py "$base/$id"
cd "$base/$id"
cmp checksums.sha256 "$expected"
sha256sum -c "$expected"
