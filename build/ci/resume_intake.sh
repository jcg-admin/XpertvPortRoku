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
        experimental-explicit-tracks-reconciled:refs/heads/feature/experimental-media-engine:refs/heads/feature/experimental-explicit-tracks) ;;
        *) fail 'Intake exceeds the reviewed lanes' ;;
    esac
    [ "$base" = f8ccce6612d6661e1969bae09db5e59d33e89320 ] || fail "Exact reviewed base differs"
    case "$head:$sha:$carrier:$size:$commits" in *PENDING*) fail "Reviewed payload identity is pending" ;; esac
    [ "$(g ls-remote "$url" "$anchor")" = "$base$tab$anchor" ] || fail 'Exact remote anchor changed'
    g fetch -q --no-tags --no-recurse-submodules "$url" "$anchor:refs/anchors/$lane"
    [ "$(g rev-parse FETCH_HEAD)" = "$base" ] || fail 'Fetched anchor differs'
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
          '') mkdir -p "$work/push-hooks"
              cat > "$work/push-hooks/pre-push" <<'HOOK'
#!/bin/sh
set -eu
read -r local_ref local_oid remote_ref remote_oid
[ "$local_oid" = "$XPR_EXPECTED_STAGE_HEAD" ] &&
[ "$remote_ref" = "$XPR_EXPECTED_STAGE_REF" ] &&
[ "$remote_oid" = 0000000000000000000000000000000000000000 ] &&
! read -r extra
HOOK
              chmod 700 "$work/push-hooks/pre-push"
              encoded=$(printf 'x-access-token:%s' "$token" | base64 | tr -d '\n')
              XPR_EXPECTED_STAGE_HEAD="$head" XPR_EXPECTED_STAGE_REF="$stage" \
              GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/jcg-admin/XpertvPortRoku.git.extraHeader \
              GIT_CONFIG_VALUE_0="Authorization: Basic $encoded" g -c http.followRedirects=false -c core.hooksPath="$work/push-hooks" \
                  push --porcelain "$url" "$head:$stage"
              unset encoded ;;
          *) fail 'Staging destination already differs' ;;
        esac
        [ "$(g ls-remote "$url" "$stage")" = "$head$tab$stage" ] || fail 'Staged ref differs'
    fi
    printf '%s %s %s %s\n' "$mode" "$lane" "$head" "$sha"
done < build/ci/resume_intake.tsv
[ "$n" = 1 ] || fail 'Wrong number of lanes'
