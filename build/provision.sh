#!/usr/bin/env bash
# Operaciones independientes por lote: adquisición no equivale a instalación.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
usage() {
    printf '%s\n' 'Uso: provision.sh --discover LOTE' \
        '     provision.sh --acquire-lot LOTE PAYLOAD --report INFORME' \
        '     provision.sh --verify-lot LOTE PAYLOAD --report INFORME' \
        '     provision.sh --intake-profile PERFIL --staging ORIGEN --cache CUSTODIA' \
        '     provision.sh --offline-lot LOTE PAYLOAD APROBACION DESTINO --approval-sha256 HASH [--profile PERFIL] [--check-only]' \
        'La entrada histórica sin argumentos no instala globalmente; seleccione un lote.' >&2
    exit 2
}
[[ $# -ge 2 ]] || usage
mode=$1
selection=$2
shift 2
# La custodia por perfil no concede autorización de adquisición ni instalación.
if [[ $mode == --intake-profile ]]; then
    exec python3 -B "$here/toolchain/intake_archives.py" --profile "$selection" "$@"
fi
lot=$selection
case "$lot" in
    dotnet_and_net48|brs|bsc|python_analysis|python_diagnostics|python_docs|ilspy|plantuml) ;;
    *) usage ;;
esac
case "$mode" in
    --discover)
        [[ $# -eq 0 ]] || usage
        exec python3 -B "$here/toolchain/native_discovery.py" "$lot" ;;
    --acquire-lot|--verify-lot)
        [[ $# -eq 3 && $2 == --report ]] || usage
        operation=${mode#--}; operation=${operation%-lot}
        exec python3 -B "$here/toolchain/acquire_x02.py" \
            "$here/toolchain/x02-lots.json" "$1" "$operation" "$lot" --report "$3" ;;
    --offline-lot|--install-lot)
        exec python3 -B "$here/toolchain/offline_provision.py" "$lot" "$@" ;;
    *) usage ;;
esac
