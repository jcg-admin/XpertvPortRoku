#!/bin/sh
# Retira sólo las referencias redundantes observadas y preservadas.
set -eu
set -f
umask 077
case "${1-}" in verify|cleanup) mode=$1 ;; *) exit 2 ;; esac
url=https://github.com/jcg-admin/XpertvPortRoku.git
token=${XPR_INTAKE_TOKEN-}
unset XPR_INTAKE_TOKEN GIT_TRACE GIT_TRACE_CURL GIT_CURL_VERBOSE
export GIT_TERMINAL_PROMPT=0 GIT_NO_REPLACE_OBJECTS=1
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
git init --bare -q --template= "$work/repo"
mkdir "$work/hooks"
cat > "$work/hooks/pre-push" <<'HOOK'
#!/bin/sh
set -eu
[ "$2" = "https://github.com/jcg-admin/XpertvPortRoku.git" ]
read -r local_ref local_oid remote_ref remote_oid
[ "$local_oid" = 0000000000000000000000000000000000000000 ]
[ "$remote_ref" = "$XPR_CLEANUP_REF" ]
[ "$remote_oid" = "$XPR_CLEANUP_OLD" ]
! read -r extra
HOOK
chmod 700 "$work/hooks/pre-push"
git_safe() { git --git-dir="$work/repo" -c credential.helper= -c core.hooksPath="$work/hooks" -c http.followRedirects=false "$@"; }
tab=$(printf '\t')
fail() { echo "$1" >&2; exit 2; }
while IFS="$tab" read -r ref old destination; do
  case "$ref:$destination" in
    refs/heads/intake/dot/resume-verified-ci:refs/heads/develop|\
    refs/heads/intake/dot/resume-verified-ci-sync:refs/heads/develop|\
    refs/heads/intake/dot/resume-verified-roku:refs/heads/develop|\
    refs/heads/intake/dot/resume-verified-experiment:refs/heads/feature/experimental-media-engine) ;;
    *) fail 'Reference outside explicit redundant staging scope' ;;
  esac
  observed=$(git_safe ls-remote "$url" "$ref")
  if [ -z "$observed" ]; then printf 'ALREADY_ABSENT %s\n' "$ref"; continue; fi
  [ "$observed" = "$old$tab$ref" ] || fail 'Staging reference changed'
  git_safe fetch -q --no-tags "$url" "$destination:refs/preserved/${destination##*/}"
  target=$(git_safe rev-parse "refs/preserved/${destination##*/}")
  [ "$(git_safe ls-remote "$url" "$destination")" = "$target$tab$destination" ] || fail 'Destination changed'
  git_safe merge-base --is-ancestor "$old" "$target" || fail 'Staging commit is not preserved'
  if [ "$mode" = cleanup ]; then
    [ -n "$token" ] || fail 'Missing scoped runner credential'
    encoded=$(printf 'x-access-token:%s' "$token" | base64 | tr -d '\n')
    XPR_CLEANUP_REF="$ref" XPR_CLEANUP_OLD="$old" \
      GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.https://github.com/jcg-admin/XpertvPortRoku.git.extraHeader \
      GIT_CONFIG_VALUE_0="Authorization: Basic $encoded" \
      git_safe push --porcelain "$url" ":$ref"
    unset encoded
    [ -z "$(git_safe ls-remote "$url" "$ref")" ] || fail 'Staging ref was not retired'
  fi
  printf '%s %s %s preserved=%s\n' "$mode" "$ref" "$old" "$target"
done < build/ci/resume_cleanup.tsv
