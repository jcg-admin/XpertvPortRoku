#!/bin/sh
# Verifica una entrega revisada en dos cuarentenas, sin mover referencias.
set -eu
set -f

deny() { printf '%s\n' "$1" >&2; exit 2; }
source_option=
case "${1-}" in
    --allow-reviewed-source|--allow-archive-guard|--allow-archive-checkpoint) source_option=$1; shift ;;
esac
[ "$#" -eq 4 ] || [ "$#" -eq 5 ] ||
    deny 'Usage: import_reviewed_git_bundle.sh [--allow-reviewed-source|--allow-archive-guard|--allow-archive-checkpoint] ABS_BUNDLE ABS_MANIFEST MANIFEST_SHA256 OBSERVED_BEFORE [ABS_NEW_VERIFIED_OUTPUT]'
bundle=$1 manifest=$2 manifest_digest=$3 observed_before=$4 output=${5-}
zero=0000000000000000000000000000000000000000

hex() {
    case "$1" in ''|*[!0-9a-f]*) return 1 ;; esac
    [ "${#1}" -eq "$2" ]
}

direct_path() {
    case "$1" in /*) ;; *) return 1 ;; esac
    physical_parent=$(CDPATH='' cd "$(dirname "$1")" && pwd -P) || return 1
    [ "$1" = "${physical_parent%/}/$(basename "$1")" ]
}

hex "$manifest_digest" 64 && hex "$observed_before" 40 ||
    deny 'Expected exact manifest SHA-256 and observed target OID'
for path in "$bundle" "$manifest"; do
    direct_path "$path" && [ -f "$path" ] && [ ! -L "$path" ] ||
        deny 'Expected direct absolute regular bundle and manifest inputs'
done

unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE GIT_QUARANTINE_PATH \
    GIT_CONFIG GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_TEMPLATE_DIR GIT_REPLACE_REF_BASE
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_NO_REPLACE_OBJECTS=1 \
    GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0 GIT_OPTIONAL_LOCKS=0 LC_ALL=C
export GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM GIT_NO_REPLACE_OBJECTS \
    GIT_NO_LAZY_FETCH GIT_TERMINAL_PROMPT GIT_OPTIONAL_LOCKS LC_ALL
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
control=$(git -C "$root" rev-parse --verify 'HEAD^{commit}')
objects=$(git -C "$root" rev-parse --path-format=absolute --git-path objects)
git_dir=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir)
if [ "$#" -eq 5 ]; then
    direct_path "$output" || deny 'Expected a direct absolute verified output'
    case "$output/" in
        "$root/"*|"$git_dir/"*) deny 'Verified output must be outside the trusted repository' ;;
    esac
    [ ! -e "$output" ] && [ ! -L "$output" ] || deny 'Expected a new verified output directory'
fi

umask 077
work=$(mktemp -d "${TMPDIR:-/tmp}/xpr-reviewed-intake.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 2' HUP INT TERM

snapshot() {
    # Copia la entrada bajo límite antes de comparar o interpretar sus bytes.
    dd if="$1" of="$2" bs=4096 count="$3" 2>/dev/null &&
        [ "$(wc -c < "$2")" -le "$4" ]
}
snapshot "$manifest" "$work/manifest.json" 257 1048576 ||
    deny 'Reviewed manifest cannot be snapshotted within one MiB'
git -C "$root" show "$control:build/ci/reviewed_bundle_manifest.py" > "$work/validator.py"
git -C "$root" show "$control:.agents/tools/git_gate.py" > "$work/git_gate.py"
validator() {
    command=$1
    shift
    python3 -I -B "$work/validator.py" ${source_option:+"$source_option"} "$command" "$work/manifest.json" "$manifest_digest" "$@"
}

fields=$(validator read) || deny 'Trusted manifest reader denied intake'
# Salida de confianza de cinco campos sin espacios internos; no se evalúa.
# shellcheck disable=SC2086
set -- $fields
[ "$#" -eq 5 ] || deny 'Invalid manifest reader response'
digest=$1 base=$2 head=$3 source_ref=$4 target_ref=$5
hex "$digest" 64 && hex "$base" 40 && hex "$head" 40 &&
    [ "$base" != "$zero" ] && [ "$head" != "$zero" ] && [ "$base" != "$head" ] ||
    deny 'Expected full bundle and Git identities'
case "$target_ref" in
    refs/heads/docs/*) ;;
    refs/heads/feature/*) [ "$source_option" = --allow-reviewed-source ] || deny 'Reviewed source intake is not enabled' ;;
    refs/heads/fix/standalone-archive-guard)
        case "$source_option" in
            --allow-archive-guard|--allow-archive-checkpoint) ;;
            *) deny 'Reviewed archive guard intake is not enabled' ;;
        esac ;;
    *) deny 'Target is outside the reviewed intake lanes' ;;
esac
[ "$source_ref" = "$target_ref" ] && git check-ref-format "$source_ref" ||
    deny 'Expected matching fully qualified reviewed branches'

# El controlador obtuvo esta observación; este script no consulta al remoto.
if [ "$source_option" != --allow-archive-checkpoint ]; then
    case "$observed_before" in
        "$zero") outcome=READY_NEW_TARGET ;;
        "$head") outcome=ALREADY_AT_REVIEWED_HEAD ;;
        *) deny 'Existing target differs from the exact reviewed head' ;;
    esac
fi
[ "$(git -C "$root" cat-file -t "$base" 2>/dev/null)" = commit ] ||
    deny 'Reviewed base is not a trusted local commit'

snapshot "$bundle" "$work/payload.bundle" 8193 33554432 ||
    deny 'Reviewed bundle cannot be snapshotted within 32 MiB'
actual=$(sha256sum < "$work/payload.bundle")
[ "${actual%% *}" = "$digest" ] || deny 'Bundle SHA-256 differs'

new_bare() {
    git init -q --bare --template= --object-format=sha1 "$1"
    printf '%s\n' "$objects" > "$1/objects/info/alternates"
}
qgit() { directory=$1; shift; git -C "$directory" -c protocol.allow=never "$@"; }
incoming=$work/incoming
verified=$work/verified
new_bare "$incoming"
[ "$(qgit "$incoming" bundle list-heads "$work/payload.bundle" 2>/dev/null)" = "$head $source_ref" ] ||
    deny 'Bundle advertises a different head or more than one ref'
qgit "$incoming" bundle verify "$work/payload.bundle" > "$work/bundle.log" 2>&1 ||
    deny 'Bundle prerequisites or structure did not verify'
qgit "$incoming" bundle unbundle "$work/payload.bundle" > "$work/import.log" 2>&1 ||
    deny 'Quarantined bundle import failed'

audit() {
    [ "$(qgit "$1" cat-file -t "$head" 2>/dev/null)" = commit ] &&
        qgit "$1" merge-base --is-ancestor "$base" "$head" ||
        deny 'Reviewed head is not a descendant of the exact base'
    qgit "$1" fsck --strict --no-dangling "$head" > "$work/fsck.log" 2>&1 ||
        deny 'Quarantined Git objects did not pass fsck'
    validator audit "$1" || deny 'Trusted manifest audit denied the commit range'
}
audit "$incoming"
if [ "$source_option" = --allow-archive-checkpoint ]; then
    reviewed_parent=$(qgit "$incoming" rev-parse --verify "$head^2") ||
        deny 'Could not identify the exact reviewed topic parent'
    case "$observed_before" in
        "$reviewed_parent") outcome=READY_CHECKPOINT_ADVANCE ;;
        "$head") outcome=ALREADY_AT_REVIEWED_HEAD ;;
        *) deny 'Existing target is not at the reviewed topic parent or checkpoint' ;;
    esac
fi

# El resultado final no conserva objetos ajenos al delta alcanzable.
printf '%s\n^%s\n' "$head" "$base" > "$work/revisions"
qgit "$incoming" pack-objects --revs --stdout --no-reuse-delta --no-reuse-object \
    < "$work/revisions" > "$work/reviewed.pack" 2> "$work/pack.log" ||
    deny 'Could not reconstruct only the reviewed reachable delta'
new_bare "$verified"
qgit "$verified" index-pack --stdin --strict < "$work/reviewed.pack" > "$work/index.log" 2>&1 ||
    deny 'The reconstructed delta did not import into the clean repository'
audit "$verified"
(cd "$verified" && python3 -I -B "$work/git_gate.py" "$base..$head") ||
    deny 'Trusted Git Gate rejected the reviewed commit range'

if [ -n "$output" ]; then
    mkdir "$output" || deny 'Could not reserve the new verified output'
    if ! mv "$verified" "$output/repository"; then
        rm -rf "$output"
        deny 'Could not retain verified quarantine repository'
    fi
fi
printf '%s\n' "VERIFIED_LOCAL_ONLY state=$outcome" \
    "source=$source_ref" "target=$target_ref" "base=$base" "head=$head" \
    "remote_before=$observed_before" "bundle_sha256=$digest" "manifest_sha256=$manifest_digest"
