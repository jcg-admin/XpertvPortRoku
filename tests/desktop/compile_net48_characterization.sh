#!/usr/bin/env bash
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 SDK_ROOT NET48_REFERENCE_DIRECTORY OUTPUT_DIRECTORY" >&2
    exit 64
fi
sdk=$(realpath "$1")
reference=$(realpath "$2")
mkdir -p "$3"
out=$(realpath "$3")
cd "$(dirname "$0")/../.."
source=$(python3 -B .agents/tools/desktop_source_layout.py "$PWD" installer)
bridge=$(python3 -B .agents/tools/desktop_source_layout.py "$PWD" bridge)
bridge_sources=("$bridge")
audio="$(dirname "$bridge")/BridgeAudioMapping.cs"
if [[ -f "$audio" ]]; then bridge_sources+=("$audio"); fi
encoder="$(dirname "$bridge")/BridgeEncoderArguments.cs"
if [[ -f "$encoder" ]]; then bridge_sources+=("$encoder"); fi
hls="$(dirname "$bridge")/BridgeHlsReadiness.cs"
if [[ -f "$hls" ]]; then bridge_sources+=("$hls"); fi
response="$(dirname "$bridge")/BridgeHttpResponse.cs"
if [[ -f "$response" ]]; then bridge_sources+=("$response"); fi
session="$(dirname "$bridge")/BridgeSessionPolicy.cs"
if [[ -f "$session" ]]; then bridge_sources+=("$session"); fi
retirement="$(dirname "$bridge")/BridgeSessionRetirement.cs"
if [[ -f "$retirement" ]]; then bridge_sources+=("$retirement"); fi
lifecycle="$(dirname "$bridge")/BridgeFfmpegLifecycle.cs"
if [[ -f "$lifecycle" ]]; then bridge_sources+=("$lifecycle"); fi
reads="$(dirname "$bridge")/BridgeHlsFileReads.cs"
if [[ -f "$reads" ]]; then bridge_sources+=("$reads"); fi
ui_updates="$(dirname "$bridge")/BridgeUiUpdates.cs"
if [[ -f "$ui_updates" ]]; then bridge_sources+=("$ui_updates"); fi
listener="$(dirname "$bridge")/BridgeTcpListenerLifecycle.cs"
if [[ -f "$listener" ]]; then bridge_sources+=("$listener"); fi
temp_workspace="$(dirname "$bridge")/BridgeTempWorkspace.cs"
if [[ -f "$temp_workspace" ]]; then bridge_sources+=("$temp_workspace"); fi
ffmpeg_discovery="$(dirname "$bridge")/BridgeFfmpegDiscovery.cs"
if [[ -f "$ffmpeg_discovery" ]]; then bridge_sources+=("$ffmpeg_discovery"); fi
export DOTNET_ROOT="$sdk" DOTNET_CLI_HOME="$out/home"
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
refs=()
for assembly in mscorlib System System.Core System.Drawing System.Windows.Forms System.Web.Extensions System.Xml System.IO.Compression; do
    refs+=("-r:$reference/$assembly.dll")
done
"$sdk/dotnet" "$sdk/sdk/8.0.428/Roslyn/bincore/csc.dll" \
    -nologo -nostdlib+ -target:exe -deterministic+ -langversion:5 -optimize+ \
    -main:XpertvPortRoku.Tests.DesktopCharacterization \
    "-out:$out/DesktopCharacterization.exe" "${refs[@]}" \
    tests/desktop/*.cs \
    "${bridge_sources[@]}" \
    "$source" > "$out/compile.log" 2>&1
sha256sum "$out/DesktopCharacterization.exe" > "$out/identity.sha256"
