#!/usr/bin/env bash
# Linux x86-64. No ejecuta los artefactos del producto.
set -euo pipefail
[[ $(uname -sm) = 'Linux x86_64' ]] || { echo "Se requiere Linux x86-64" >&2; exit 1; }
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
locks="$here/toolchain"
root=$(cd "$here/.." && pwd)
parent=$(dirname "$root")
if [[ ${1:-} = --offline ]]; then
    [[ $# = 6 ]] || {
        echo "Uso: $0 --offline lote insumos destino adjudicacion sha256" >&2
        exit 2
    }
    exec python3 -B "$root/research/worker03/inc-0003/provisioning.py" \
        install "$2" "$3" --dest "$4" --approval "$5" \
        --approval-sha256 "$6"
fi
[[ $# = 0 ]] || { echo "Uso: $0 [--offline ...]" >&2; exit 2; }
for tool in uv cmp curl tar gzip sha256sum sha512sum npm node ffmpeg ffprobe java dot strace ss objdump git; do
    command -v "$tool" >/dev/null || { echo "Falta $tool" >&2; exit 1; }
done
source "$here/env.sh"
[[ "$XPR_TOOLS" = /* ]] || { echo "XPR_TOOLS debe ser absoluto" >&2; exit 1; }
[[ "$XPR_CACHE" = /* ]] || { echo "XPR_CACHE debe ser absoluto" >&2; exit 1; }
[[ $(node --version) = v24.* && $(npm --version) = 11.* ]] || { echo "Se requieren Node 24 y npm 11" >&2; exit 1; }
ffmpeg -hide_banner -encoders | grep -w libx264
ffprobe -version | sed -n 1p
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
cd "$root"
[[ $(dotnet --version) == 8.0.428 ]] || { echo "SDK incompatible" >&2; exit 1; }
dotnet "$DOTNET_ROOT/sdk/8.0.428/Roslyn/bincore/csc.dll" -version
unset PYTHONPATH PYTHONHOME VIRTUAL_ENV
uv sync --locked --no-build
source "$here/env.sh"
uv pip check --python "$UV_PROJECT_ENVIRONMENT/bin/python"
node_root="$XPR_TOOLS/node"
if [[ ! -d "$node_root" ]]; then
    stage=$(mktemp -d "$XPR_TOOLS/node.XXXXXXXX")
    bash "$here/node-tools.sh" "$stage/node"
    mv -T "$stage/node" "$node_root"
    rmdir "$stage"
fi
for item in bsc:.roku-tools brs:.xpr; do
    folder="$node_root/${item#*:}"
    for file in package.json package-lock.json; do
        cmp "$locks/${item%:*}/$file" "$folder/$file"
    done
    (cd "$folder" && npm ls --all --json --cache "$XPR_CACHE/npm" | cmp installed.json -)
    "$folder/node_modules/.bin/${item%:*}" --version
    target="$parent/${item#*:}"
    if [[ ! -e "$target" ]]; then
        ln -sT "$folder" "$target"
    elif [[ ! "$target" -ef "$folder" ]]; then
        echo "Se conserva $target previo. Para aislamiento completo usar un directorio padre nuevo." >&2
    fi
done
docs="$node_root/.roku-tools"
[[ -e "$docs/venv" ]] || ln -sT "$UV_PROJECT_ENVIRONMENT" "$docs/venv"
[[ "$docs/venv" -ef "$UV_PROJECT_ENVIRONMENT" ]]
jar=plantuml-1.2025.4.jar
digest=$(awk -v file="$jar" '$2 == file {print $1}' "$locks/support.sha256")
if [[ ! -e "$docs/plantuml.jar" ]]; then
    part=$(mktemp "$docs/jar.XXXXXXXX")
    curl --proto '=https' --proto-redir '=https' --retry 3 -fsSL "https://repo.maven.apache.org/maven2/net/sourceforge/plantuml/plantuml/1.2025.4/$jar" -o "$part"
    echo "$digest  $part" | sha256sum -c -
    mv "$part" "$docs/plantuml.jar"
fi
echo "$digest  $docs/plantuml.jar" | sha256sum -c -
java -jar "$docs/plantuml.jar" -testdot
uv run --locked --no-build python -I -B build/toolchain/verify.py
echo "Activar con source build/env.sh"
