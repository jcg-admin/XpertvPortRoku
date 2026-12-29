#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fixture=$work/fixture
git clone -qs --no-checkout "$root" "$fixture"
base=$(git -C "$root" rev-parse HEAD)
zero=0000000000000000000000000000000000000000
ref=refs/heads/qa/dot-intake-smoke
target=$ref
export GIT_AUTHOR_NAME='Nestor Monroy' GIT_AUTHOR_EMAIL='46802445+NestorMonroy@users.noreply.github.com' GIT_COMMITTER_NAME='jcg-admin' GIT_COMMITTER_EMAIL='169318663+jcg-admin@users.noreply.github.com'
make_head() (
  index=$(mktemp "$work/index.XXXXXX"); rm "$index"; export GIT_INDEX_FILE=$index
  git -C "$fixture" read-tree "$1"
  oid=$(printf '%s\n' "${3-XPR synthetic bundle intake proof. No product changes or credentials.}" | git -C "$fixture" hash-object -w --stdin)
  git -C "$fixture" update-index --add --cacheinfo "100644,$oid,$2"
  tree=$(git -C "$fixture" write-tree)
  git -C "$fixture" commit-tree "$tree" -p "$1" -m 'Add synthetic intake fixture' -m 'Exercise local quarantine without writing a published reference.'
)
bundle=$work/fixture.bundle
head=$(make_head "$base" doc/quality/intake-synthetic-proof.txt)
git -C "$fixture" update-ref "$ref" "$head"
git -C "$fixture" bundle create "$bundle" "$ref" "^$base"
checksum=$(sha256sum "$bundle"); checksum=${checksum%% *}
invoke() { sh "$root/build/ci/import_git_bundle.sh" "$@"; }
before=$(git -C "$root" show-ref --head)
invoke "$bundle" "$checksum" "$ref" "$base" "$head" "$target" "$zero" "$zero"
invoke "$bundle" "$checksum" "$ref" "$base" "$head" "$target" "$base" "$base" "$work/retained"
test "$(git -C "$work/retained/repository" cat-file -t "$head")" = commit
test -z "$(git -C "$work/retained/repository" for-each-ref)"
test "$before" = "$(git -C "$root" show-ref --head)"
reject() {
  if invoke "$@" > "$work/reject.out" 2> "$work/reject.log"; then echo 'Unexpected PASS'; exit 1; fi
  test ! -s "$work/reject.out"
  cat "$work/reject.log"
}
reject "$bundle" "$zero$zero" "$ref" "$base" "$head" "$target" "$zero" "$zero"
wrong=$(printf '%064d' 1)
reject "$bundle" "$wrong" "$ref" "$base" "$head" "$target" "$zero" "$zero"
reject "$bundle" "$checksum" refs/heads/qa/different "$base" "$head" "$target" "$zero" "$zero"
reject "$bundle" "$checksum" "$ref" "$base" "$head" refs/heads/develop "$zero" "$zero"
reject "$bundle" "$checksum" "$ref" "$base" "$head" "$target" "$base" "$zero"
reject "$bundle" "$checksum" "$ref" "$base" "$head" "$target" "$head" "$head"
bad=$(make_head "$base" .github/workflows/unexpected.yml)
git -C "$fixture" update-ref "$ref" "$bad"
git -C "$fixture" bundle create "$work/bad.bundle" "$ref" "^$base"
checksum=$(sha256sum "$work/bad.bundle"); checksum=${checksum%% *}
reject "$work/bad.bundle" "$checksum" "$ref" "$base" "$bad" "$target" "$zero" "$zero" "$work/rejected-export"
test ! -e "$work/rejected-export"

private=$(make_head "$base" doc/quality/intake-synthetic-proof.txt 'The fixture contains unintended content.')
git -C "$fixture" update-ref "$ref" "$private"
git -C "$fixture" bundle create "$work/private.bundle" "$ref" "^$base"
checksum=$(sha256sum < "$work/private.bundle"); checksum=${checksum%% *}
reject "$work/private.bundle" "$checksum" "$ref" "$base" "$private" "$target" "$zero" "$zero" "$work/unexpected-private-export"
test ! -e "$work/unexpected-private-export"
test "$before" = "$(git -C "$root" show-ref --head)"
