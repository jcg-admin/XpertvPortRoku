#!/usr/bin/env bash
# Publica únicamente commits existentes de la rama autorizada; no cambia credenciales.
set -euo pipefail
case "${1:---check}" in
    --check|--push) action="${1:---check}" ;;
    *) printf 'Usage: %s [--check|--push]\n' "$0" >&2; exit 2 ;;
esac
test "$#" -le 1
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
export GIT_TERMINAL_PROMPT=0
remote=https://github.com/jcg-admin/XpertvPortRoku
branch=refs/heads/xpr-coord-operational-milestone
push_options=(-c push.followTags=false -c push.recurseSubmodules=no)
if [[ "${XPR_GIT_CREDENTIAL_SOURCE:-configured}" == gh ]]; then
    push_options+=(-c credential.helper= -c 'credential.https://github.com.helper=!gh auth git-credential')
elif [[ "${XPR_GIT_CREDENTIAL_SOURCE:-configured}" != configured ]]; then
    printf 'Unsupported Git credential source\n' >&2
    exit 2
fi
test -z "$(git status --porcelain)"
local_head="$(git rev-parse HEAD)"
git -c fetch.recurseSubmodules=false fetch --no-tags "$remote" "$branch"
upstream="$(git rev-parse FETCH_HEAD)"
git merge-base --is-ancestor "$upstream" "$local_head"
if [[ "$upstream" == "$local_head" ]]; then
    printf 'Already current at %s\n' "$local_head"
    exit 0
fi
git diff --check "$upstream".."$local_head"
# Revisar los commits completos, no sólo el delta final.
if git log --format= --name-only "$upstream..$local_head" |
    grep -Ei '(^|/)(bld07|reference-custody|incoming-references)(/|$)|(^|/)(publicar_ota|publish_ota)\.py$|\.(zip|xlsx|bundle|tar\.gz|tar\.xz|pkg|exe)$' >/dev/null; then
    printf 'Restricted publication paths in pending commits\n' >&2
    exit 2
fi
python3 -B .agents/tools/git_gate.py "$upstream..$local_head"
git fsck --strict --no-dangling
git "${push_options[@]}" push --dry-run --porcelain "$remote" "$local_head:$branch"
test "$local_head" = "$(git rev-parse HEAD)"
if [[ "$action" == --push ]]; then
    # Un avance remoto concurrente no puede sobrescribirse con push ordinario.
    git "${push_options[@]}" push --porcelain "$remote" "$local_head:$branch"
    published="$(git ls-remote --exit-code "$remote" "$branch" | cut -f1)"
    test "$published" = "$local_head"
    printf 'Verified remote HEAD: %s\n' "$published"
else
    printf 'Dry run only. Local HEAD: %s; remote HEAD: %s\n' "$local_head" "$upstream"
fi
