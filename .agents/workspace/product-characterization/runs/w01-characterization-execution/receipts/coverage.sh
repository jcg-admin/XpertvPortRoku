set -eu
: "${tools:?Set tools to the absolute tool root}"
: "${results:?Set results to a new absolute directory}"
mkdir "$results"
channel="$PWD/XuperTV Roku vmanguangua fixed"
tasks="$channel/components/Tasks"
tests="$PWD/tests/roku"
brs="$tools/brs/node_modules/.bin/brs"
bsc="$tools/bsc/node_modules/.bin/bsc"
unset NODE_OPTIONS NODE_PATH
"$brs" --version
"$bsc" --version
record_suite() {
    local label=$1 runtime_root=$2 status=0
    shift 2
    node "$collector" "$tools/brs/node_modules/brs" "$results/$label.json" "$runtime_root" "$@" > "$results/$label.log" 2>&1 || status=$?
    echo "$status" > "$results/$label.exit"
}
status=0
(cd "$channel" && "$bsc" --createPackage false \
    --copyToStaging false --deploy false) > "$results/channel.log" 2>&1 || status=$?
echo "$status" > "$results/channel.exit"
record_suite audio "$channel" "$channel/source/d29a3.brs" \
    "$tasks/TsAudioProxy.brs" "$tests/TsAudioProxyTests.brs"
record_suite manifest "$channel" "$tasks/68d2f.brs" \
    "$tests/ManifestProxyTests.brs"
xml_suite() {
    local label=$1 component=$2
    shift 2
    local -a scripts=()
    while read -r uri; do
        scripts+=("$channel/$uri")
    done < <(grep -oP 'uri="pkg:/\K[^"]+\.brs' "$tasks/$component.xml")
    test "${#scripts[@]}" -gt 0
    record_suite "$label" "$channel" "${scripts[@]}" \
        "$tests/check_value.brs" "$@" "$tests/$label.brs"
}
xml_suite manifest_window ManifestProxy
xml_suite bridge_transport BridgeTask
packets="$tests/transport_packets.brs"
xml_suite track_selection TsAudioProxy "$packets"
xml_suite codec_capabilities CodecProbeTask "$packets"
xml_suite audio_language_priority TsAudioProxy "$packets"
for label in playback_transitions session_ownership audio_ownership; do
    host="$results/$label"
    mkdir "$host"
    cp -R "$channel"/{manifest,components,source} "$host/"
    cp "$tests"/{check_value,player_events}.brs "$host/"
    cp "$tests/$label.brs" "$host/active_cases.brs"
    record_suite "$label" "$host" "$tests/player_host.brs"
    diff -qr "$channel/components" "$host/components"
    diff -qr "$channel/source" "$host/source"
    cmp "$channel/manifest" "$host/manifest"
done
for log in "$results"/*.log; do
    echo "$(basename "$log") exit=$(cat "${log%.log}.exit")"
    grep -c '^PASS ' "$log" || true
    grep -E '^FAIL |^FAILURES=|ERROR|Error' "$log" || true
done
