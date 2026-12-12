#!/usr/bin/env bash
# Recuperar un candidato con las huellas publicadas en este checkout.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
revision=${1:?Indicar SHA completo}
profile=${2:-optimized}
[[ $revision =~ ^[a-f0-9]{40}$ && $profile =~ ^(optimized|diagnostic)$ ]] || exit 2
id=$revision-$profile
expected="$root/build/manifests/$id/checksums.sha256"
test -s "$expected"
source "$root/build/env.sh"
export BSC="${BSC:-$root/../.roku-tools/node_modules/.bin/bsc}"
base=$(mktemp -d)
echo "Directorio de recuperación $base"
git clone -q --no-checkout "$(git -C "$root" remote get-url origin)" "$base/source"
cd "$base/source"
git checkout -q --detach "$revision"
python3 -B build/candidates.py --profile "$profile" --output "$base/$id"
python3 -B build/contracts.py "$base/$id"
cd "$base/$id"
cmp checksums.sha256 "$expected"
sha256sum -c "$expected"
