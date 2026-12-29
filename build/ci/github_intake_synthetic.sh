#!/bin/sh
# Adaptador GitHub para una prueba sintética pública, no para entregas reales.
set -eu
umask 077
[ "$#" = 1 ] || exit 2
mode=$1
case "$mode" in verify|promote) ;; *) exit 2 ;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
url=https://github.com/jcg-admin/XpertvPortRoku.git
base=0dafd2c842a21f559068396d4282ee3add857904
head=222992cad3fd627a8ab7b0efcffe57e470c7ef45
carrier=6a261dffacbae891f2ecc8dacc82238e52352678
digest=070624dc740772d263e249346f317eebca4252c7fdb0c6ba1d16b91708096beb
target=refs/heads/qa/dot-intake-smoke
transport=refs/heads/intake/dot/synthetic-receipt
zero=0000000000000000000000000000000000000000
GIT_TERMINAL_PROMPT=0
export GIT_TERMINAL_PROMPT
work=$(mktemp -d)
staging=refs/heads/intake/dot/verified-synthetic-${work##*.}-$head
trap 'rm -rf "$work"' EXIT

observed=$(git -c credential.helper= ls-remote "$url" "$target")
test -z "$observed" || { echo 'Synthetic target is not absent' >&2; exit 2; }
git -c credential.helper= -c core.hooksPath=/dev/null fetch --no-tags --no-recurse-submodules "$url" "$transport"
test "$(git rev-parse FETCH_HEAD)" = "$carrier"
git cat-file blob "$carrier:payload.bundle" > "$work/payload.bundle"
test "$(wc -c < "$work/payload.bundle")" -eq 792
git -c credential.helper= -c core.hooksPath=/dev/null fetch --no-tags --no-recurse-submodules "$url" "$base"
test "$(git rev-parse FETCH_HEAD)" = "$base"
sh build/ci/import_git_bundle.sh "$work/payload.bundle" "$digest" "$target" "$base" "$head" "$target" "$zero" "$zero" "$work/checked"
[ "$mode" = promote ] || exit 0

# La única promoción autorizada aquí es el fixture público de OID fijo.
: "${XPR_INTAKE_TOKEN:?Missing isolated publisher credential}"
observed_staging=$(git -c credential.helper= ls-remote "$url" "$staging")
[ -z "$observed_staging" ] || { echo "Staging ref already exists" >&2; exit 2; }
encoded=$(printf 'x-access-token:%s' "$XPR_INTAKE_TOKEN" | base64 | tr -d '\n')
GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/jcg-admin/XpertvPortRoku.git.extraHeader \
        GIT_CONFIG_VALUE_0="Authorization: Basic $encoded" git -C "$work/checked/repository" \
        -c credential.helper= -c core.hooksPath=/dev/null -c http.followRedirects=false \
        push --porcelain "$url" "$head:$staging"
unset encoded
tab=$(printf '\t')
test "$(git -c credential.helper= ls-remote "$url" "$staging")" = "$head$tab$staging"
# POST de creación, no PATCH de actualización: pierde la carrera en vez de sobrescribir.
python3 -I -B build/ci/github_intake_create_synthetic_ref.py
test "$(git -c credential.helper= ls-remote "$url" "$target")" = "$head$tab$target"
printf 'PROMOTED_SYNTHETIC %s %s\n' "$head" "$target"
