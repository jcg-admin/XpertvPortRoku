#!/bin/sh
# Preparación local y plan reproducible de release, sin construir ni publicar.
set -eu

case "${1-}" in
    plan) [ "$#" -eq 3 ] || [ "$#" -eq 4 ] || exit 2 ;;
    check-promotion) [ "$#" -eq 3 ] || [ "$#" -eq 4 ] || exit 2 ;;
    review) [ "$#" -eq 4 ] || exit 2 ;;
    draft-changelog|rehearse) [ "$#" -eq 3 ] || exit 2 ;;
    prepare) [ "$#" -eq 2 ] || exit 2 ;;
    *) printf '%s\n' 'Usage: release.sh plan canary|stable FULL_COMMIT [X.Y.Z]' \
        '       release.sh check-promotion FULL_COMMIT RECEIPT_JSON [BASE_COMMIT]' \
        '       release.sh review BASE_COMMIT CANDIDATE_COMMIT REHEARSAL_JSON' \
        '       release.sh draft-changelog BASE_COMMIT CANDIDATE_COMMIT' \
        '       release.sh rehearse BASE_COMMIT CANDIDATE_COMMIT' \
        '       release.sh prepare X.Y.Z' >&2; exit 2 ;;
esac
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0
python=$(sh build/ci/python_path.sh "${PYTHON:-python3}")
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
exec "$python" -B build/ci/release_plan.py "$@"
