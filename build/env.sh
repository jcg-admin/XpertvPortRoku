#!/usr/bin/env bash
# Cargar con source desde Bash después del aprovisionamiento.
export XPR_TOOLS="${XPR_TOOLS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/.xpr-build}"
export XPR_CACHE="${XPR_CACHE:-$XPR_TOOLS/cache}"
export DOTNET_ROOT="$XPR_TOOLS/dotnet"
export XPR_NET48="$XPR_TOOLS/downloads/net48.nupkg"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
export DOTNET_CLI_HOME="$XPR_TOOLS/home"
export UV_PROJECT_ENVIRONMENT="$XPR_TOOLS/venv" UV_CACHE_DIR="$XPR_CACHE/uv"
export PATH="$DOTNET_ROOT:$XPR_TOOLS/node/.roku-tools/node_modules/.bin:$XPR_TOOLS/node/.xpr/node_modules/.bin:$PATH"
if [[ -x "$UV_PROJECT_ENVIRONMENT/bin/python" ]]; then
    unset PYTHONPATH PYTHONHOME
    export PATH="$UV_PROJECT_ENVIRONMENT/bin:$PATH"
elif [[ -d "$XPR_TOOLS/analysis" ]]; then
    # Transición para sesiones provisionadas con analysis.lock.
    export PYTHONPATH="$XPR_TOOLS/analysis${PYTHONPATH:+:$PYTHONPATH}"
fi
