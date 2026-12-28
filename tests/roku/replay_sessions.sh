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
channel="$PWD/xupertv-roku"
tests="$PWD/tests/roku"
brs="$tools/brs/node_modules/.bin/brs"
bsc="$tools/bsc/node_modules/.bin/bsc"
[[ $("$brs" --version) = 0.45.0 && $("$bsc" --version) = 0.73.9 ]]

# El adaptador es una opción de simulación; no se usa en cobertura ni de forma implícita.
adapter_mode=${XPR_SCENEGRAPH_ADAPTER:-off}
adapter_args=()
adapter_expression='s|^$|&|'
xpr_brs_cli="$tools/brs/node_modules/brs/bin/cli.js"
xpr_scenegraph_runner="$tests/run_scenegraph_brs.mjs"
case "$adapter_mode" in
    off) ;;
    on)
        if [[ ${coverage:-off} = on || ! -f $xpr_scenegraph_runner ]]; then
            echo "NOT_RUN SceneGraph adapter requires its runner and coverage=off" >&2
            exit 1
        fi
        adapter_args=(--adapter "$xpr_scenegraph_runner")
        adapter_expression='s|"$brs" -r |xpr_replay_brs -r |g'
        export xpr_brs_cli xpr_scenegraph_runner
        xpr_replay_brs() { node "$xpr_scenegraph_runner" "$xpr_brs_cli" "$@"; }
        export -f xpr_replay_brs
        ;;
    *) echo "NOT_RUN Set XPR_SCENEGRAPH_ADAPTER to on or off" >&2; exit 1 ;;
esac

# No iniciar las suites si brs no puede registrar un componente XML propio.
preflight_log="${results}.scenegraph.log"
if ! (set -C; {
    printf 'scenegraph_adapter=%s; physical=NOT_RUN\n' "$adapter_mode"
    node "$tests/check_scenegraph_prerequisite.mjs" "$xpr_brs_cli" "${adapter_args[@]}"
} > "$preflight_log" 2>&1); then
    printf 'NOT_RUN session replay; inspect %s or select a fresh results path\n' "$preflight_log" >&2
    exit 1
fi

# Proyecta la ruta actual al ejecutar la receta archivada sin editarla.
run_archived_recipe() {
    local recipe=$1
    local policy_expression='s|^$|&|'
    if [[ -f "$channel/source/TsAudioLanguagePolicy.brs" ]]; then
        policy_expression='s|"$tasks/TsAudioProxy.brs"|"$channel/source/TsAudioLanguagePolicy.brs" "$tasks/TsAudioProxy.brs"|g'
    fi
    if [[ -f "$channel/components/Tasks/ManifestProxy.brs" ]]; then
        [[ ! -e "$channel/components/Tasks/68d2f.brs" ]] || return 1
        bash <(sed -e 's|/68d2f[.]brs|/ManifestProxy.brs|g' -e 's|/XuperTV Roku vmanguangua fixed|/xupertv-roku|g' -e 's|/source/d29a3[.]brs|/source/ChannelUtilities.brs|g' -e "$policy_expression" -e "$adapter_expression" "$recipe")
    elif [[ $adapter_mode = on ]]; then
        bash <(sed -e "$adapter_expression" "$recipe")
    else
        bash "$recipe"
    fi
}
if [[ ${coverage:-off} = on ]]; then
    export collector="$receipts/hits.cjs"
    run_archived_recipe "$receipts/coverage.sh"
else
    run_archived_recipe "$receipts/replay.sh"
fi

host="$results/session_delivery"
mkdir "$host"
cp -R "$channel"/{manifest,components,source} "$host/"
cp "$tests"/{check_value,player_events}.brs "$host/"
cp "$tests/session_delivery.brs" "$host/active_cases.brs"
sed -n 's/^SESSION_RESULTS //p' "$results/bridge_transport.log" \
    > "$host/session_results.json"
if [[ $(wc -l < "$host/session_results.json") -ne 1 ]]; then
    echo "NOT_RUN Expected one BridgeTask result batch" >&2
    exit 1
fi
status=0
if [[ ${coverage:-off} = on ]]; then
    node "$collector" "$tools/brs/node_modules/brs" \
        "$results/session_delivery.json" "$host" "$tests/player_host.brs" \
        > "$host.log" 2>&1 || status=$?
elif [[ $adapter_mode = on ]]; then
    xpr_replay_brs -r "$host" "$tests/player_host.brs" > "$host.log" 2>&1 || status=$?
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
check_suite manifest_window 48
check_suite playback_transitions 31
check_suite bridge_transport 35
check_suite session_ownership 46
check_suite session_delivery 64
check_suite audio_ownership 39
check_suite track_selection 35
check_suite codec_capabilities 23
check_suite audio_language_priority 10
exit "$outcome"
