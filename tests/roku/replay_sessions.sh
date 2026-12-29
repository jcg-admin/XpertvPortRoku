#!/usr/bin/env bash
# Pasa ambas respuestas de BridgeTask al reproductor.
set -euo pipefail
: "${tools:?Set tools to the absolute tool root}"
: "${results:?Set results to a new absolute directory}"
is_absolute_path() { [[ $1 = /* || $1 = [a-zA-Z]:/* ]]; }
is_absolute_path "$tools" && is_absolute_path "$results" && [[ ! -e $results ]] || {
    echo "NOT_RUN Use absolute tool paths and a new absolute results directory" >&2
    exit 1
}
unset NODE_OPTIONS NODE_PATH
export tools results
runs="$PWD/.agents/workspace/product-characterization/runs"
receipts="$runs/w01-characterization-execution/receipts"
channel="$PWD/xupertv-roku"
archive_channel_expression='s|^$|&|'
if [[ -n ${XPR_ROKU_SOURCE_ROOT:-} ]]; then
    channel="$XPR_ROKU_SOURCE_ROOT"
    if ! is_absolute_path "$channel" || [[ ! -f "$channel/manifest" || ! -d "$channel/source" ]] ||
        [[ ! -f "$channel/components/VideoPlayer/VideoPlayer.xml" &&
           ! -f "$channel/components/playback/VideoPlayer.xml" &&
           ! -f "$channel/components/VideoPlayer.xml" ]]; then
        echo "NOT_RUN Set XPR_ROKU_SOURCE_ROOT to an absolute composed source directory" >&2
        exit 1
    fi
    # No interpolar la ruta dentro de sed: la receta lee la variable exportada.
    archive_channel_expression='s|^channel="\$PWD/XuperTV Roku vmanguangua fixed"$|channel="$xpr_replay_channel"|'
elif [[ -d "$PWD/xupertv-app/src" || -d "$PWD/xupertv-lib/src" ]]; then
    echo "NOT_RUN Set XPR_ROKU_SOURCE_ROOT to an absolute composed source directory" >&2
    exit 1
elif [[ ! -d $channel && -d "$PWD/XuperTV Roku vmanguangua fixed" ]]; then
    channel="$PWD/XuperTV Roku vmanguangua fixed"
fi
xpr_replay_channel=$channel
export xpr_replay_channel
tests="$PWD/tests/roku"
xpr_node_exe=${XPR_NODE_EXE:-node}
xpr_brs_cli="$tools/brs/node_modules/brs/bin/cli.js"
xpr_bsc_cli="$tools/bsc/node_modules/brighterscript/dist/cli.js"
xpr_replay_node() { "$xpr_node_exe" "$@"; }
brs_expression='s|^$|&|'
bsc_expression='s|^$|&|'
collector_expression='s|^$|&|'
node_mode=legacy
if [[ -n ${XPR_NODE_EXE:-} ]]; then
    if ! is_absolute_path "$xpr_node_exe" || [[ ! -f $xpr_node_exe ]] ||
        [[ $(xpr_replay_node --version) != v22.16.0 ]]; then
        echo "NOT_RUN XPR_NODE_EXE must select an absolute private Node 22.16.0 executable" >&2
        exit 1
    fi
    node_mode=private
    xpr_replay_brs_regular() { xpr_replay_node "$xpr_brs_cli" "$@"; }
    xpr_replay_bsc() { xpr_replay_node "$xpr_bsc_cli" "$@"; }
    brs_expression='s|"$brs" |xpr_replay_brs |g'
    bsc_expression='s|"$bsc" |xpr_replay_bsc |g'
    collector_expression='s|node "$collector"|xpr_replay_node "$collector"|g'
else
    xpr_replay_brs_regular() { "$tools/brs/node_modules/.bin/brs" "$@"; }
    xpr_replay_bsc() { "$tools/bsc/node_modules/.bin/bsc" "$@"; }
fi
[[ $(xpr_replay_brs_regular --version) = 0.45.0 && $(xpr_replay_bsc --version) = 0.73.9 ]]

# El adaptador es una opción de simulación; no se usa en cobertura ni de forma implícita.
adapter_mode=${XPR_SCENEGRAPH_ADAPTER:-off}
adapter_args=()
xpr_scenegraph_runner="$tests/run_scenegraph_brs.mjs"
case "$adapter_mode" in
    off) ;;
    on)
        if [[ ${coverage:-off} = on || ! -f $xpr_scenegraph_runner ]]; then
            echo "NOT_RUN SceneGraph adapter requires its runner and coverage=off" >&2
            exit 1
        fi
        adapter_args=(--adapter "$xpr_scenegraph_runner")
        if [[ $node_mode = legacy ]]; then
            brs_expression='s|"$brs" -r |xpr_replay_brs -r |g'
        fi
        ;;
    *) echo "NOT_RUN Set XPR_SCENEGRAPH_ADAPTER to on or off" >&2; exit 1 ;;
esac

xpr_replay_brs() {
    if [[ $adapter_mode = on && $1 = -r ]]; then
        xpr_replay_node "$xpr_scenegraph_runner" "$xpr_brs_cli" "$@"
    else
        xpr_replay_brs_regular "$@"
    fi
}
export xpr_node_exe xpr_brs_cli xpr_bsc_cli xpr_scenegraph_runner adapter_mode
export -f xpr_replay_node xpr_replay_brs_regular xpr_replay_brs xpr_replay_bsc

# No iniciar las suites si brs no puede registrar un componente XML propio.
preflight_log="${results}.scenegraph.log"
if ! (set -C; {
    printf 'scenegraph_adapter=%s; node_driver=%s; physical=NOT_RUN\n' "$adapter_mode" "$node_mode"
    xpr_replay_node "$tests/check_scenegraph_prerequisite.mjs" "$xpr_brs_cli" "${adapter_args[@]}"
} > "$preflight_log" 2>&1); then
    printf 'NOT_RUN session replay; inspect %s or select a fresh results path\n' "$preflight_log" >&2
    exit 1
fi

xpr_component_xml() {
    case "$2" in
        ManifestProxy) printf '%s\n' "$1/$xpr_playback_component_root/hls/ManifestProxy.xml" ;;
        BridgeTask)
            local current="$1/components/VideoPlayer/bridge/BridgeTask"
            local previous="$1/components/bridge/BridgeTask"
            if [[ -e "$current.xml" || -e "$current.brs" ]]; then
                [[ -f "$current.xml" && -f "$current.brs" &&
                   ! -e "$previous.xml" && ! -e "$previous.brs" &&
                   ! -e "$1/components/Tasks/BridgeTask.xml" &&
                   ! -e "$1/components/Tasks/BridgeTask.brs" ]] || return 1
                printf '%s\n' "$current.xml"
            else
                [[ -f "$previous.xml" && -f "$previous.brs" ]] || return 1
                printf '%s\n' "$previous.xml"
            fi
            ;;
        TsAudioProxy) printf '%s\n' "$1/$xpr_playback_component_root/audio/TsAudioProxy.xml" ;;
        CodecProbeTask)
            local component="$1/components/HomeScreen/CodecProbeTask/CodecProbeTask.xml"
            local previous="$1/components/playback/compatibility/CodecProbeTask.xml"
            if [[ -f "$component" ]]; then
                [[ ! -e "$previous" ]] || return 1
                printf '%s\n' "$component"
            else
                printf '%s\n' "$previous"
            fi
            ;;
        *) return 1 ;;
    esac
}
export -f xpr_component_xml

# Proyecta la ruta actual al ejecutar la receta archivada sin editarla.
run_archived_recipe() {
    local recipe=$1
    local policy_expression='s|^$|&|'
    if [[ -f "$channel/source/TsAudioLanguagePolicy.brs" ]]; then
        policy_expression='s|"$tasks/TsAudioProxy.brs"|"$channel/source/TsAudioLanguagePolicy.brs" "$tasks/TsAudioProxy.brs"|g'
    fi
    local xpr_playback_component_root=components/playback
    if [[ -f "$channel/components/VideoPlayer/hls/ManifestProxy.brs" ]]; then
        [[ ! -e "$channel/components/playback/hls/ManifestProxy.brs" ]] || return 1
        xpr_playback_component_root=components/VideoPlayer
    fi
    export xpr_playback_component_root
    if [[ -f "$channel/$xpr_playback_component_root/hls/ManifestProxy.brs" ]]; then
        [[ ! -d "$channel/components/Tasks" ]] || return 1
        bash <(sed -e "$archive_channel_expression" -e 's|/XuperTV Roku vmanguangua fixed|/xupertv-roku|g' \
            -e 's|/source/d29a3[.]brs|/source/ChannelUtilities.brs|g' -e "$policy_expression" \
            -e 's|"$tasks/TsAudioProxy[.]brs"|"$channel/$xpr_playback_component_root/audio/TsAudioProxy.brs"|g' \
            -e 's|"$tasks/68d2f[.]brs"|"$channel/$xpr_playback_component_root/hls/ManifestProxy.brs"|g' \
            -e 's|"$tasks/\$component[.]xml"|"$(xpr_component_xml "$channel" "$component")"|g' \
            -e "$brs_expression" -e "$bsc_expression" -e "$collector_expression" "$recipe")
    elif [[ -f "$channel/components/Tasks/ManifestProxy.brs" ]]; then
        [[ ! -e "$channel/components/Tasks/68d2f.brs" ]] || return 1
        bash <(sed -e "$archive_channel_expression" -e 's|/68d2f[.]brs|/ManifestProxy.brs|g' -e 's|/XuperTV Roku vmanguangua fixed|/xupertv-roku|g' -e 's|/source/d29a3[.]brs|/source/ChannelUtilities.brs|g' -e "$policy_expression" -e "$brs_expression" -e "$bsc_expression" -e "$collector_expression" "$recipe")
    elif [[ $adapter_mode = on || $node_mode = private || -n ${XPR_ROKU_SOURCE_ROOT:-} ]]; then
        bash <(sed -e "$archive_channel_expression" -e "$brs_expression" -e "$bsc_expression" -e "$collector_expression" "$recipe")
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
    xpr_replay_node "$collector" "$tools/brs/node_modules/brs" \
        "$results/session_delivery.json" "$host" "$tests/player_host.brs" \
        > "$host.log" 2>&1 || status=$?
else
    xpr_replay_brs -r "$host" "$tests/player_host.brs" > "$host.log" 2>&1 || status=$?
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
