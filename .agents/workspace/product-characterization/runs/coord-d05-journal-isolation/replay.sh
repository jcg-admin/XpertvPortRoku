#!/usr/bin/env bash
# Ejecuta el arnés portable; sin ACL, Windows, ni kit 0007.
set -euo pipefail
test "$#" = 3
repo=$(realpath "$1")
sdk=$(realpath "$2")
target=$(realpath -m "$3")
this=$(cd "$(dirname "$0")" && pwd)
test ! -e "$target"
mkdir -p "$target"
cd "$target"
test "$("$sdk/dotnet" --version)" = 8.0.428
git -C "$repo" show '63ded07:XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs' > Installer.original
python -B "$this/compose.py"
refs=()
for ref in "$sdk"/packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0/*.dll; do
    refs+=("-r:$ref")
done
test "${#refs[@]}" -gt 20
csc="$sdk/sdk/8.0.428/Roslyn/bincore/csc.dll"
cp "$this/Probe.runtimeconfig.json" ./
"$sdk/dotnet" "$csc" -nologo -nostdlib -target:exe -out:Probe.dll "${refs[@]}" Direct.cs "$this/Isolation.cs"
"$sdk/dotnet" Probe.dll > current.log
cmp "$this/cases.log" current.log
echo "PASS: 4 observaciones portables con denegación sintética"
