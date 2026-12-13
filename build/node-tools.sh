#!/usr/bin/env bash
# Seleccionar un consumidor; mantener la recepción autorizada común.
set -euo pipefail
[[ $# -ge 2 && ( $2 == brs || $2 == bsc ) ]] || {
    echo 'Indicar operación explícita y consumidor brs o bsc; DESTINO legacy no instala ambos.' >&2; exit 2;
}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
exec bash "$here/provision.sh" "$@"
