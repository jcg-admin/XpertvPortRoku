#!/bin/sh
# Recepción acotada a los OID revisados, sin ejecutar código entrante.
set -eu
set -f
umask 077
[ "$#" = 1 ] || exit 2
case "$1" in verify|stage) mode=$1 ;; *) exit 2 ;; esac
url=https://github.com/jcg-admin/XpertvPortRoku.git
token=${XPR_INTAKE_TOKEN-}
unset XPR_INTAKE_TOKEN GIT_TRACE GIT_TRACE_CURL GIT_CURL_VERBOSE
export GIT_TERMINAL_PROMPT=0 GIT_NO_REPLACE_OBJECTS=1
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trusted=$work/trusted.git
carriers=$work/carriers.git
repo=$trusted
git init --bare -q --template= "$trusted"
git init --bare -q --template= "$carriers"
g() { git --git-dir="$repo" -c credential.helper= -c protocol.file.allow=never "$@"; }
tab=$(printf '\t')
fail() { printf '%s\n' "$1" >&2; exit 2; }
n=0
while IFS="$tab" read -r lane anchor base head source sha carrier carrier_ref size commits; do
    n=$((n+1))
    repo=$trusted
    case "$lane:$anchor:$source" in
        ci-sync:refs/heads/develop:refs/heads/refactor/verify-development-integration) ;;
        *) fail 'Intake exceeds the reviewed lanes' ;;
    esac
    [ "$(g ls-remote "$url" "$anchor")" = "$base$tab$anchor" ] || fail 'Exact remote anchor changed'
    g fetch -q --no-tags --no-recurse-submodules "$url" "$anchor:refs/anchors/$lane"
    [ "$(g rev-parse FETCH_HEAD)" = "$base" ] || fail 'Fetched anchor differs'
    prior=fd4e329a87d89034b7ada61ba39e0571504accb4
    g fetch -q --no-tags --no-recurse-submodules "$url" "$source:refs/anchors/prior"
    [ "$(g rev-parse FETCH_HEAD)" = "$prior" ] || fail 'PR head changed'
    repo=$carriers
    g fetch -q --depth=1 --no-tags --no-recurse-submodules "$url" "$carrier_ref:refs/anchors/carrier"
    [ "$(g rev-parse FETCH_HEAD)" = "$carrier" ] || fail 'Carrier differs'
    [ "$(g cat-file -s "$carrier:$lane.bundle")" = "$size" ] || fail 'Payload size differs'
    g cat-file blob "$carrier:$lane.bundle" > "$work/item"
    observed=$(sha256sum < "$work/item")
    [ "${observed%% *}" = "$sha" ] || fail 'Payload SHA differs'
    repo=$work/verified-$lane.git
    git init --bare -q --template= "$repo"
    printf '%s\n' "$trusted/objects" > "$repo/objects/info/alternates"
    [ "$(g bundle list-heads "$work/item")" = "$head $source" ] || fail 'Payload advertises different refs'
    g bundle verify "$work/item"
    g bundle unbundle "$work/item" >/dev/null
    g merge-base --is-ancestor "$base" "$head" || fail 'Unrelated provenance'
    [ "$(g rev-list --count "$base..$head")" = "$commits" ] || fail 'Incoming commit count differs'
    g merge-base --is-ancestor "$prior" "$head" || fail 'Previous PR head is not preserved'
    [ "$(g show -s --format=%P "$head")" = "$prior $base" ] || fail 'Synchronization parents differ'
    g diff --check "$base..$head"
    g fsck --strict --no-dangling "$head"
    gate=$PWD/.agents/tools/git_gate.py
    (cd "$repo" && python3 -I -B "$gate" "$base..$head")
    if [ "$mode" = stage ]; then
        [ -n "$token" ] || fail 'Missing scoped runner credential'
        stage=refs/heads/intake/dot/resume-verified-$lane
        actual=$(g ls-remote "$url" "$stage")
        case "$actual" in
          "$head$tab$stage") ;;
          '') encoded=$(printf 'x-access-token:%s' "$token" | base64 | tr -d '\n')
              GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/jcg-admin/XpertvPortRoku.git.extraHeader \
              GIT_CONFIG_VALUE_0="Authorization: Basic $encoded" g -c http.followRedirects=false \
                  push --porcelain "$url" "$head:$stage"
              unset encoded ;;
          *) fail 'Staging destination already differs' ;;
        esac
        [ "$(g ls-remote "$url" "$stage")" = "$head$tab$stage" ] || fail 'Staged ref differs'
    fi
    printf '%s %s %s %s\n' "$mode" "$lane" "$head" "$sha"
done < build/ci/resume_intake.tsv
[ "$n" = 1 ] || fail 'Wrong number of lanes'
