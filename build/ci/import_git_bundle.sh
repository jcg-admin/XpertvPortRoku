#!/bin/sh
# Verifica un commit sintético en cuarentena sin actualizar referencias.
set -eu
set -f

deny() { printf '%s\n' "$1" >&2; exit 2; }
[ "$#" -eq 8 ] || [ "$#" -eq 9 ] || deny 'Usage: import_git_bundle.sh ABS_BUNDLE SHA256 SOURCE_REF BASE HEAD TARGET_REF EXPECTED_BEFORE OBSERVED_BEFORE [ABS_NEW_VERIFIED_OUTPUT]'
bundle=$1 digest=$2 source_ref=$3 base=$4 head=$5 target_ref=$6
expected_before=$7 observed_before=$8 output=${9-}
zero=0000000000000000000000000000000000000000
proof_path=doc/quality/intake-synthetic-proof.txt

hex() {
    case "$1" in ''|*[!0-9a-f]*) return 1 ;; esac
    [ "${#1}" -eq "$2" ]
}

hex "$digest" 64 && hex "$base" 40 && hex "$head" 40 &&
    hex "$expected_before" 40 && hex "$observed_before" 40 &&
    [ "$base" != "$zero" ] && [ "$head" != "$zero" ] && [ "$base" != "$head" ] ||
    deny 'Expected exact SHA-256 and full Git commit identities'
case "$source_ref" in refs/heads/*) ;; *) deny 'Expected a fully qualified source branch' ;; esac
case "$target_ref" in
    refs/heads/qa/*|refs/heads/feature/*|refs/heads/fix/*|refs/heads/refactor/*|refs/heads/docs/*|refs/heads/release/*) ;;
    *) deny 'Target branch is outside the synthetic intake allowlist' ;;
esac
case "$bundle" in /*) ;; *) deny 'Expected an absolute bundle path' ;; esac
[ -f "$bundle" ] && [ ! -L "$bundle" ] || deny 'Expected a direct regular bundle file'

# OBSERVED_BEFORE se obtiene por separado del controlador de confianza.
# Este proceso no hace red, no autentica al controlador y no concede un push.
[ "$expected_before" = "$observed_before" ] ||
    deny 'Trusted observed target does not match expected remote before'
[ "$observed_before" = "$zero" ] || [ "$observed_before" = "$base" ] ||
    deny 'Existing target is not at the exact accepted base'

unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE GIT_QUARANTINE_PATH \
    GIT_CONFIG GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_TEMPLATE_DIR GIT_REPLACE_REF_BASE
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_NO_REPLACE_OBJECTS=1 \
    GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0 GIT_OPTIONAL_LOCKS=0 LC_ALL=C
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM GIT_NO_REPLACE_OBJECTS \
    GIT_NO_LAZY_FETCH GIT_TERMINAL_PROMPT GIT_OPTIONAL_LOCKS LC_ALL
git check-ref-format "$source_ref" && git check-ref-format "$target_ref" ||
    deny 'Invalid fully qualified branch'
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
[ "$(git -C "$root" cat-file -t "$base" 2>/dev/null)" = commit ] ||
    deny 'Accepted base is not a trusted local commit'
if [ -n "$output" ]; then
    case "$output" in /*) ;; *) deny 'Verified output must be absolute' ;; esac
    parent=$(CDPATH='' cd "$(dirname "$output")" && pwd -P)
    [ "$output" = "${parent%/}/$(basename "$output")" ] || deny 'Verified output must have a direct parent'
    case "$output/" in "$root/"*) deny 'Verified output must be outside the trusted checkout' ;; esac
    [ ! -e "$output" ] && [ ! -L "$output" ] || deny 'Expected a new verified output directory'
elif [ "$#" -eq 9 ]; then
    deny 'Expected a new verified output directory'
fi
control=$(git -C "$root" rev-parse --verify 'HEAD^{commit}')
objects=$(git -C "$root" rev-parse --path-format=absolute --git-path objects)

umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/xpr-bundle-intake.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 2' HUP INT TERM
# Verifica los mismos bytes que consume el importador, con lectura acotada.
dd if="$bundle" of="$work/payload.bundle" bs=4096 count=257 2>/dev/null ||
    deny 'Could not snapshot the bundle'
[ "$(wc -c < "$work/payload.bundle")" -le 1048576 ] ||
    deny 'Synthetic intake bundle exceeds one MiB'
actual=$(sha256sum < "$work/payload.bundle")
[ "${actual%% *}" = "$digest" ] || deny 'Bundle SHA-256 differs'

git -C "$root" show "$control:.agents/tools/git_gate.py" > "$work/git_gate.py"
git init -q --bare --template= --object-format=sha1 "$work/quarantine"
printf '%s\n' "$objects" > "$work/quarantine/objects/info/alternates"
qgit() { git -C "$work/quarantine" -c protocol.allow=never "$@"; }
[ "$(qgit bundle list-heads "$work/payload.bundle" 2>/dev/null)" = "$head $source_ref" ] ||
    deny 'Bundle advertises a different head or more than one ref'
qgit bundle verify "$work/payload.bundle" > "$work/verify.log" 2>&1 ||
    deny 'Bundle prerequisites or structure did not verify'
qgit bundle unbundle "$work/payload.bundle" > "$work/import.log" 2>&1 ||
    deny 'Quarantined bundle import failed'
[ "$(qgit cat-file -t "$head" 2>/dev/null)" = commit ] &&
    qgit merge-base --is-ancestor "$base" "$head" &&
    [ "$(qgit rev-list --parents --max-count=1 "$head")" = "$head $base" ] ||
    deny 'Expected exactly one new commit and the accepted base as sole parent'
qgit fsck --strict --no-dangling "$head" > "$work/fsck.log" 2>&1 ||
    deny 'Quarantined Git objects did not pass fsck'
[ "$(qgit diff-tree --no-commit-id --no-renames --name-only -r "$base" "$head")" = "$proof_path" ] ||
    deny 'Synthetic intake may only change the exact proof path'
entry=$(qgit ls-tree "$head" -- "$proof_path")
tab=$(printf '\t')
case "$entry" in "100644 blob "*"${tab}$proof_path") ;; *) deny 'Proof path is not a regular tracked file' ;; esac
size=$(qgit cat-file -s "$head:$proof_path")
[ "$size" -gt 0 ] && [ "$size" -le 4096 ] || deny 'Synthetic proof file size is out of range'
printf '%s\n' 'XPR synthetic bundle intake proof. No product changes or credentials.' > "$work/expected-proof"
qgit cat-file blob "$head:$proof_path" > "$work/observed-proof"
cmp -s "$work/expected-proof" "$work/observed-proof" || deny 'Synthetic proof bytes differ'
(cd "$work/quarantine" && python3 -I -B "$work/git_gate.py" "$base..$head") ||
    deny 'Trusted Git Gate rejected the quarantined commit'
if [ -n "$output" ]; then
    # No se conserva el pack recibido: sólo los objetos alcanzables del delta.
    printf '%s\n^%s\n' "$head" "$base" > "$work/revisions"
    qgit pack-objects --revs --stdout --no-reuse-delta --no-reuse-object \
        < "$work/revisions" > "$work/verified.pack" 2> "$work/pack.log" ||
        deny 'Could not isolate reachable bundle objects'
    git init -q --bare --template= --object-format=sha1 "$work/verified"
    printf '%s\n' "$objects" > "$work/verified/objects/info/alternates"
    git -C "$work/verified" -c protocol.allow=never index-pack --stdin --strict \
        < "$work/verified.pack" > "$work/retained.log" 2>&1 &&
        git -C "$work/verified" fsck --strict --no-dangling "$head" > "$work/retained-fsck.log" 2>&1 ||
        deny 'Reachable-only retained repository did not verify'
    mkdir "$output" || deny 'Could not reserve new verified output'
    if ! mv "$work/verified" "$output/repository"; then
        rm -rf "$output"
        deny 'Could not retain verified quarantine repository'
    fi
fi
printf 'READY_LOCAL_ONLY source=%s target=%s base=%s head=%s remote_before=%s sha256=%s\n' \
    "$source_ref" "$target_ref" "$base" "$head" "$observed_before" "$digest"
