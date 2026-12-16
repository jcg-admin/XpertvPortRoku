#!/usr/bin/env bash
# Pasa ambas respuestas de BridgeTask al reproductor.
set -euo pipefail
: "${tools:?Set tools to the absolute tool root}"
: "${results:?Set results to a new absolute directory}"
[[ $tools = /* && $results = /* && ! -e $results ]]
unset NODE_OPTIONS NODE_PATH
export tools results
runs="$PWD/.agents/workspace/product-characterization/runs"
receipts="$runs/w01-characterization-execution/receipts"
channel="$PWD/XuperTV Roku vmanguangua fixed"
tests="$PWD/tests/roku"
brs="$tools/brs/node_modules/.bin/brs"
bsc="$tools/bsc/node_modules/.bin/bsc"
[[ $("$brs" --version) = 0.45.0 && $("$bsc" --version) = 0.73.9 ]]

# Reutiliza las dos formas de ejecución del despacho.
if [[ ${coverage:-off} = on ]]; then
    export collector="$receipts/hits.cjs"
    bash "$receipts/coverage.sh"
else
    bash "$receipts/replay.sh"
fi

host="$results/session_delivery"
mkdir "$host"
cp -R "$channel"/{manifest,components,source} "$host/"
cp "$tests"/{check_value,player_events}.brs "$host/"
cp "$tests/session_delivery.brs" "$host/active_cases.brs"
sed -n 's/^SESSION_RESULTS //p' "$results/bridge_transport.log" \
    > "$host/session_results.json"
if [[ $(wc -l < "$host/session_results.json") -ne 1 ]]; then
    echo "NOT_RUN Expected one pair of BridgeTask results" >&2
    exit 1
fi
status=0
if [[ ${coverage:-off} = on ]]; then
    node "$collector" "$tools/brs/node_modules/brs" \
        "$results/session_delivery.json" "$host" "$tests/player_host.brs" \
        > "$host.log" 2>&1 || status=$?
else
    "$brs" -r "$host" "$tests/player_host.brs" > "$host.log" 2>&1 || status=$?
fi
echo "$status" > "$host.exit"
diff -qr "$channel/components" "$host/components"
diff -qr "$channel/source" "$host/source"
cmp "$channel/manifest" "$host/manifest"

# brs puede devolver cero cuando una comparación falla.
outcome=0
check_suite() {
    local suite=$1 count=$2 log="$results/$1.log"
    local passed
    passed=$(grep -c '^PASS ' "$log" || true)
    echo "$suite $passed/$count"
    if grep -E '^(FAIL |NOT_RUN )' "$log" ||
        [[ $(cat "$results/$suite.exit") != 0 || $passed != "$count" ]] ||
        [[ $(grep '^FAILURES=' "$log") != "FAILURES= 0" ]]; then
        outcome=1
    fi
}
[[ $(cat "$results/channel.exit") = 0 ]] || outcome=1
check_suite audio 19
check_suite manifest 12
check_suite manifest_window 23
check_suite playback_transitions 31
check_suite bridge_transport 32
check_suite session_ownership 46
check_suite session_delivery 24
check_suite audio_ownership 39
check_suite track_selection 22
check_suite codec_capabilities 16
check_suite audio_language_priority 10
exit "$outcome"
