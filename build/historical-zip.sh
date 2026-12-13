#!/bin/sh
# Target histórico candidato: no depende de SDK .NET.
set -eu
if [ "$#" -ne 2 ]; then
    printf '%s\n' 'Uso: historical-zip.sh ART-003|ART-004 OUTPUT' >&2
    exit 2
fi
case "$1" in
    ART-003|ART-004) artifact=$1 ;;
    *) printf '%s\n' 'Artefacto histórico no admitido' >&2; exit 2 ;;
esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
exec "${PYTHON:-python3}" -B \
    "$root/research/worker01/inc-0011/historical_admission.py" \
    "$root" "$artifact" \
    "$root/research/worker01/inc-0010/profiles/$artifact.json" "$2"
