#!/usr/bin/env bash
# Ejecutar fronteras productivas independientes de WinForms bajo net8 Linux.
# No restaura paquetes, no invoca código de red ni simula un formulario.
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 SDK_ROOT FIXTURES_ROOT OUTPUT_DIRECTORY" >&2
    exit 64
fi
sdk=$(realpath "$1")
fixtures=$(realpath "$2")
mkdir -p "$3"
out=$(realpath "$3")
cd "$(dirname "$0")/../.."
source=$(python3 -B .agents/tools/desktop_source_layout.py "$PWD" installer)
bridge=$(python3 -B .agents/tools/desktop_source_layout.py "$PWD" bridge)
# El archivo productivo es unitario por compatibilidad con consumidores csc.
# Extraer literalmente sus declaraciones independientes, sin reescribir cuerpos.
{
    printf '%s\n' 'using System;' 'using System.IO;' 'using System.IO.Compression;' 'using System.Collections.Generic;' 'using System.Security.Cryptography;' 'using System.Runtime.InteropServices;' 'using Microsoft.Win32.SafeHandles;' 'using System.Text;' 'using System.Text.RegularExpressions;' 'namespace XuperTvInstaller {'
    awk '/^    internal sealed class PackageSelection</{copy=1} /^    public class MainForm : Form/{copy=0} copy' "$source"
    printf '%s\n' 'internal static class MainForm {'
    awk '/^        private sealed class UpdateAuthority/{copy=1} /^        private static void RequireUpdate/{copy=0} copy' "$source"
    awk '/^        private static void RequireUpdate/{copy=1} /^        private static bool IsAdmittedUpdateSource/{copy=0} copy' "$source"
    awk '/^        private static int UpdateManifestVersion/{copy=1} /^        private void RetireDownload/{copy=0} copy' "$source"
    printf '%s\n' '}}'
} > "$out/ProductDeclarations.cs"
# Predicados de Bridge utilizados en la frontera de respuesta; no se simula Form.
{
    printf '%s\n' 'using System;' 'using System.IO;' 'using System.Text;' 'namespace XuperTvBridge { internal static class BridgeForm {'
    session="$(dirname "$bridge")/BridgeSessionPolicy.cs"
    if [[ -f "$session" ]]; then
        awk '/^        private static bool IsCurrentOwner/{copy=1} /^    }$/{copy=0} copy' "$session"
    else
        awk '/^        private static bool IsCurrentOwner/{copy=1} /^        private (static string BuildVideoEncoderArguments|bool LaunchTranscode)/{copy=0} copy' "$bridge"
    fi
    response="$(dirname "$bridge")/BridgeHttpResponse.cs"
    if [[ -f "$response" ]]; then
        awk '/^        private static bool SendJson/{copy=1} /^    }$/{copy=0} copy' "$response"
    else
        awk '/^        private static bool SendJson/{copy=1} /^        private static Dictionary<string, string> ToStrDict/{copy=0} copy' "$bridge"
    fi
    printf '%s\n' '}}'
} > "$out/BridgeDeclarations.cs"
# Reutilizar el ejecutor y casos ZIP existentes; excluir los métodos dependientes de Form.
{
    printf '%s\n' 'using System;' 'using System.IO;' 'using System.Reflection;' 'namespace XpertvPortRoku.Tests {' 'internal static partial class DesktopCharacterization {'
    awk '/^        private static readonly CaseRunner Runner/{copy=1} /^        private static void LanguageAliasesAreNormalized/{copy=0} copy' tests/desktop/DesktopCharacterization.cs
    printf '%s\n' 'private static int Main(string[] args) {' 'PackageSelectionCharacterization.RunAll(Runner);' 'RunPackageCases(args[0]);' 'RunDeflateBoundaryCases(args[0]);' 'RunAdmissionLimitCases(args[0]);' 'RunSessionResponseCases();' 'HarnessCharacterization.RunAll(Runner);' 'return Runner.ExitCode;' '}}}'
} > "$out/PortableEntry.cs"
export DOTNET_ROOT="$sdk" DOTNET_CLI_HOME="$out/home"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
refs=()
for assembly in "$sdk/packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0/"*.dll; do
    refs+=("-r:$assembly")
done
"$sdk/dotnet" "$sdk/sdk/8.0.428/Roslyn/bincore/csc.dll" \
    -nologo -nostdlib+ -target:exe -deterministic+ -langversion:5 -optimize+ \
    -main:XpertvPortRoku.Tests.DesktopCharacterization \
    "-out:$out/PortableCharacterization.dll" "${refs[@]}" \
    "$out/ProductDeclarations.cs" "$out/BridgeDeclarations.cs" "$out/PortableEntry.cs" \
    tests/desktop/CaseRunner.cs tests/desktop/PackageSelectionCharacterization.cs \
    tests/desktop/PackageAdmissionTests.cs tests/desktop/SessionResponseCharacterization.cs \
    tests/desktop/HarnessCharacterization.cs > "$out/compile.log" 2>&1
printf '%s\n' '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}' > "$out/PortableCharacterization.runtimeconfig.json"
sha256sum "$source" "$bridge" "$out/BridgeDeclarations.cs" "$out/ProductDeclarations.cs" "$out/PortableEntry.cs" "$out/PortableCharacterization.dll" > "$out/identities.sha256"
set +e
"$sdk/dotnet" "$out/PortableCharacterization.dll" "$fixtures" > "$out/results.log" 2>&1
status=$?
set -e
printf '%s\n' "$status" > "$out/exit-code.txt"
cat "$out/results.log"
exit "$status"
