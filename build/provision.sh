#!/usr/bin/env bash
# Linux x86-64. No ejecuta los artefactos del producto.
set -euo pipefail
[[ $(uname -sm) = 'Linux x86_64' ]] || { echo "Se requiere Linux x86-64" >&2; exit 1; }
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
locks="$here/toolchain"
source "$here/env.sh"
[[ "$XPR_TOOLS" = /* ]] || { echo "XPR_TOOLS debe ser absoluto" >&2; exit 1; }
mkdir -p "$XPR_TOOLS"/{downloads,home}
cd "$XPR_TOOLS/downloads"
fetch() {
    local name=$1 url=$2 part
    if [[ ! -f "$name" ]]; then
        part=$(mktemp "$name.XXXXXXXX")
        curl --proto '=https' --proto-redir '=https' --retry 3 -fsSL "$url" -o "$part"
        echo "$(awk -v file="$name" '$2 == file {print $1}' "$locks/downloads.sha256")  $part" | sha256sum -c -
        mv "$part" "$name"
    fi
}
archive=dotnet-sdk-8.0.428-linux-x64.tar.gz
fetch "$archive" "https://builds.dotnet.microsoft.com/dotnet/Sdk/8.0.428/$archive"
fetch net48.nupkg https://api.nuget.org/v3-flatcontainer/microsoft.netframework.referenceassemblies.net48/1.0.3/microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg
sha256sum -c "$locks/downloads.sha256"
echo "33212bb99a2bf003973d41106c7e8fe94208a12958ff601d4a476be379403c85a7dc9183a6ec64dfb44ded7102965be09f35add1758e68e9251bae7891d7b7bf  $archive" | sha512sum -c -
if [[ ! -d "$DOTNET_ROOT" ]]; then
    stage=$(mktemp -d "$XPR_TOOLS/sdk.XXXXXXXX")
    tar -xzf "$archive" --no-same-owner -C "$stage"
    mv -T "$stage" "$DOTNET_ROOT"
fi
(cd "$DOTNET_ROOT" && sha256sum -c "$locks/compiler.sha256")
if [[ ! -d "$XPR_TOOLS/analysis" ]]; then
    stage=$(mktemp -d "$XPR_TOOLS/python.XXXXXXXX")
    python3 -I -m pip --isolated install --no-cache-dir --disable-pip-version-check \
        --require-hashes --only-binary=:all: --no-compile --target "$stage" -r "$locks/analysis.lock"
    mv -T "$stage" "$XPR_TOOLS/analysis"
fi
# Evitar que otro SDK o lector del sistema pase la comprobación por accidente.
python3 -s - <<'PY'
from importlib import import_module
from importlib.metadata import version
from pathlib import Path
import os
root = Path(os.environ['XPR_TOOLS']) / 'analysis'
for name, expected in [('dncil', '1.0.2'), ('dnfile', '0.17.0'), ('pefile', '2024.8.26')]:
    if version(name) != expected or not Path(import_module(name).__file__).is_relative_to(root):
        raise SystemExit('Instalación incompatible de ' + name)
    print(name, expected)
PY
"$DOTNET_ROOT/dotnet" "$DOTNET_ROOT/sdk/8.0.428/Roslyn/bincore/csc.dll" -version
echo "Activar con source build/env.sh"
