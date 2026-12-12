#!/usr/bin/env bash
# Cargar con source desde Bash después del aprovisionamiento.
export XPR_TOOLS="${XPR_TOOLS:-/workspace/.xpr-build}"
export DOTNET_ROOT="$XPR_TOOLS/dotnet"
export XPR_NET48="$XPR_TOOLS/downloads/net48.nupkg"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
export DOTNET_CLI_HOME="$XPR_TOOLS/home"
export PATH="$DOTNET_ROOT:$PATH"
export PYTHONPATH="$XPR_TOOLS/analysis${PYTHONPATH:+:$PYTHONPATH}"
