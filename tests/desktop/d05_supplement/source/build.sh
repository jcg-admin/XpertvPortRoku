#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
echo '33212bb99a2bf003973d41106c7e8fe94208a12958ff601d4a476be379403c85a7dc9183a6ec64dfb44ded7102965be09f35add1758e68e9251bae7891d7b7bf  sdk.tar.gz' | sha512sum -c
echo '8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2  net48.nupkg' | sha256sum -c
python3 -I -B - <<'PY'
from pathlib import Path
s=Path('Installer.original').read_text(encoding='utf-8')
Path('Declarations.cs').write_text('using System; using System.IO; using System.Collections.Generic; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles; using System.Text; using System.Security.Cryptography; namespace XuperTvInstaller {\n'+s[s.index('    internal sealed class PackageSelection<'):s.index('    public class MainForm : Form')]+'}\n', encoding='utf-8')
PY
export DOTNET_ROOT="$PWD/sdk" DOTNET_CLI_HOME="$PWD/home" DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
refs=()
for r in mscorlib System System.Core System.Web.Extensions; do refs+=("-r:refs/build/.NETFramework/v4.8/$r.dll"); done
for d in build-one build-two; do
 mkdir -p "$d"
 sdk/dotnet sdk/sdk/8.0.428/Roslyn/bincore/csc.dll -nologo -langversion:5 -nostdlib+ -target:exe -deterministic+ -optimize+ "${refs[@]}" -out:"$d/D05Supplement.exe" Declarations.cs Supplement.cs > "$d/compile.log" 2>&1 || { cat "$d/compile.log"; exit 1; }
done
cmp build-one/D05Supplement.exe build-two/D05Supplement.exe
sha256sum build-one/D05Supplement.exe Supplement.cs Installer.original Declarations.cs
