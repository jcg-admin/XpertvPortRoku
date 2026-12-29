#!/bin/sh
# Adaptador GitHub; el manifiesto aprobado forma parte sólo del receptor.
set -eu
set -f
umask 077
[ "$#" = 1 ] || exit 2
mode=$1
case "$mode" in verify|promote) ;; *) exit 2 ;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
cd "$root"
manifest=$root/build/ci/reviewed_caption_manifest.json
manifest_sha=3fd2fb194c3e8ac9d101013ce0576a8aa9d62c796dce6df0c6fcc96826154c17
url=https://github.com/jcg-admin/XpertvPortRoku.git
carrier=f84d71a07ffc36584a512d7d942e1829bb871e42
transport=refs/heads/intake/dot/reviewed-caption-guide
zero=0000000000000000000000000000000000000000
publisher_token=${XPR_INTAKE_TOKEN-}
unset XPR_INTAKE_TOKEN GIT_TRACE GIT_TRACE_PACKET GIT_TRACE_CURL GIT_CURL_VERBOSE
GIT_TERMINAL_PROMPT=0
export GIT_TERMINAL_PROMPT
fields=$(python3 -I -B build/ci/reviewed_bundle_manifest.py read "$manifest" "$manifest_sha")
# Campos no ambiguos y sin espacios, validados en el manifiesto aprobado.
# shellcheck disable=SC2086
set -- $fields
[ "$#" = 5 ] || exit 2
base=$2 head=$3 target=$5
tab=$(printf '\t')
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
staging=refs/heads/intake/dot/reviewed-object-${work##*.}-$head
remote_ref() { git -c credential.helper= ls-remote "$url" "$1"; }
fail() { printf '%s\n' "$1" >&2; exit 2; }
[ "$(remote_ref refs/heads/develop)" = "$base${tab}refs/heads/develop" ] || fail 'Reviewed develop anchor changed'
actual=$(remote_ref "$target")
case "$actual" in
    "") observed=$zero ;;
    "$head$tab$target") observed=$head ;;
    *) fail 'Reviewed target diverges; no change made' ;;
esac
git -c credential.helper= -c core.hooksPath=/dev/null fetch --no-tags --no-recurse-submodules "$url" "$transport"
[ "$(git rev-parse FETCH_HEAD)" = "$carrier" ] || fail 'Carrier ref changed'
[ "$(git cat-file -s "$carrier:payload.bundle")" -eq 1140 ] || fail 'Unexpected carrier payload size'
git cat-file blob "$carrier:payload.bundle" > "$work/payload.bundle"
git -c credential.helper= -c core.hooksPath=/dev/null fetch --no-tags --no-recurse-submodules "$url" "$base"
[ "$(git rev-parse FETCH_HEAD)" = "$base" ] || fail 'Unexpected fetched base'
sh build/ci/import_reviewed_git_bundle.sh "$work/payload.bundle" "$manifest" "$manifest_sha" "$observed" "$work/checked"
[ "$mode" = promote ] || exit 0
if [ "$observed" = "$head" ]; then
    [ "$(remote_ref "$target")" = "$head$tab$target" ] || fail 'Previously admitted target changed'
    printf 'ALREADY_PUBLISHED %s %s\n' "$head" "$target"
    exit 0
fi
[ -n "$publisher_token" ] || fail 'Missing isolated publisher credential'
[ -z "$(remote_ref "$staging")" ] || fail 'Reviewed staging ref is occupied'
encoded=$(printf 'x-access-token:%s' "$publisher_token" | base64 | tr -d '\n')
GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/jcg-admin/XpertvPortRoku.git.extraHeader \
    GIT_CONFIG_VALUE_0="Authorization: Basic $encoded" git -C "$work/checked/repository" \
    -c credential.helper= -c core.hooksPath=/dev/null -c http.followRedirects=false \
    push --porcelain "$url" "$head:$staging"
unset encoded
[ "$(remote_ref "$staging")" = "$head$tab$staging" ] || fail 'Staged object differs from reviewed head'
if ! XPR_INTAKE_TOKEN=$publisher_token python3 -I -B build/ci/github_intake_create_reviewed_ref.py "$target" "$head"; then
    [ "$(remote_ref "$target")" = "$head$tab$target" ] || fail 'Create-only target rejected or ambiguous'
fi
unset publisher_token
[ "$(remote_ref "$target")" = "$head$tab$target" ] || fail 'Reviewed target readback differs'
printf 'PUBLISHED_REVIEWED %s %s\n' "$head" "$target"
