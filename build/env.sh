#!/usr/bin/env bash
# La detección no activa runtimes; se requiere una adjudicación independiente.
export XPR_TOOLS="${XPR_TOOLS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/.xpr-build}"
export XPR_CACHE="${XPR_CACHE:-$XPR_TOOLS/cache}"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
export DOTNET_CLI_HOME="${DOTNET_CLI_HOME:-$XPR_TOOLS/home}"
export UV_CACHE_DIR="${UV_CACHE_DIR:-$XPR_CACHE/uv}"
if [[ -n ${XPR_ACTIVATION:-} || -n ${XPR_ACTIVATION_SHA256:-} || -n ${XPR_PYTHON_GROUP:-} ]]; then
    _xpr_here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
    if ! _xpr_exports=$(python3 -B "$_xpr_here/toolchain/native_activation.py" \
        "${XPR_ACTIVATION:-}" "${XPR_ACTIVATION_SHA256:-}"); then
        unset _xpr_here _xpr_exports
        return 1 2>/dev/null || exit 1
    fi
    # No mezclar variables heredadas de otra adjudicación.
    unset DOTNET_ROOT XPR_NET48 BRS BSC UV_PROJECT_ENVIRONMENT \
        XPR_PYTHON_ANALYSIS XPR_PYTHON_DIAGNOSTICS XPR_PYTHON_DOCS
    eval "$_xpr_exports"
    if [[ -n ${XPR_PYTHON_ANALYSIS:-}${XPR_PYTHON_DIAGNOSTICS:-}${XPR_PYTHON_DOCS:-} ]]; then
        unset PYTHONPATH PYTHONHOME VIRTUAL_ENV
    fi
    unset _xpr_here _xpr_exports
fi
# Las variables proporcionadas explícitamente por el operador se conservan;
# no se añaden directorios privados detectados al PATH automáticamente.
