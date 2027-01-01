#!/bin/sh
# Validación de fuentes app/lib y campaña BrightScript sin empaquetar.
set -eu

case "${1-}" in
    --restore) [ "$#" -eq 1 ] || exit 2 ;;
    --existing) [ "$#" -eq 2 ] || exit 2 ;;
    *) printf '%s\n' 'Usage: roku_verify.sh --restore | --existing ABSOLUTE_TOOL_ROOT' >&2; exit 2 ;;
esac
root=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"
unset NODE_OPTIONS NODE_PATH GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE \
    GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR GIT_NAMESPACE
export GIT_NO_REPLACE_OBJECTS=1 GIT_NO_LAZY_FETCH=1 GIT_TERMINAL_PROMPT=0
checkout_status=$(git status --porcelain=v1 --untracked-files=all)
[ -z "$checkout_status" ] ||
    { printf '%s\n' 'Expected a clean checkout' >&2; exit 2; }
revision=$(git rev-parse --verify HEAD)
node=${XPR_NODE_EXE:-$(command -v node)}
[ -f "$node" ] && [ "$("$node" --version)" = v22.16.0 ] ||
    { printf '%s\n' 'Expected Node 22.16.0' >&2; exit 2; }
node_dir=$(CDPATH='' cd "$(dirname "$node")" && pwd -P)
PATH=$node_dir:$PATH
export PATH
python=$(sh build/ci/python_path.sh "${PYTHON:-python3}")
unset MSYS2_ARG_CONV_EXCL MSYS_NO_PATHCONV
temp_root=${TMPDIR:-/tmp}
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) temp_root=$(cygpath -au -- "$temp_root") ;;
esac
work=$(mktemp -d "$temp_root/xpr-ci-roku.XXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM

if [ "$1" = --restore ]; then
    # Se restaura una copia efímera desde los locks públicos, sin hooks npm.
    tools=$work/tools
    npm=$node_dir/npm
    [ -f "$npm" ] && [ "$("$npm" --version)" = 10.9.2 ] ||
        { printf '%s\n' 'Expected npm 10.9.2 from the same Node installation' >&2; exit 2; }
    : > "$work/user.npmrc"
    : > "$work/global.npmrc"
    # Se conservan sólo los tarballs npm; npm ci valida integridad y reconstruye.
    npm_cache=${XPR_NPM_CACHE_DIR:-$work/cache}
    case $(uname -s) in
        MINGW*|MSYS*|CYGWIN*)
            case "$npm_cache" in
                /*|[A-Za-z]:/*|[A-Za-z]:\\*)
                    npm_cache=$(cygpath -au -- "$npm_cache") ;;
                *) npm_cache= ;;
            esac
            ;;
    esac
    case "$npm_cache" in
        /*) ;;
        *) printf '%s\n' 'Expected an absolute npm cache path' >&2; exit 2 ;;
    esac
    for consumer in brs bsc; do
        mkdir -p "$tools/$consumer"
        for file in package.json package-lock.json; do
            git cat-file blob "$revision:build/toolchain/$consumer/$file" > "$tools/$consumer/$file"
        done
        "$python" -B - "$tools/$consumer/package-lock.json" <<'PY'
import json
from pathlib import Path
import sys

lock = json.loads(Path(sys.argv[1]).read_bytes())
for name, entry in lock["packages"].items():
    if name and (not entry.get("resolved", "").startswith("https://registry.npmjs.org/")
                 or not entry.get("integrity", "").startswith("sha512-")):
        raise SystemExit(f"Unpinned or non-registry dependency: {name}")
PY
        (
            cd "$tools/$consumer"
            "$npm" ci --ignore-scripts --engine-strict --no-audit --no-fund \
                --registry=https://registry.npmjs.org/ --cache "$npm_cache" --prefer-offline \
                --userconfig "$work/user.npmrc" --globalconfig "$work/global.npmrc"
        )
    done
else
    tools=$(CDPATH='' cd "$2" && pwd -P)
fi
for consumer in brs bsc; do
    for file in package.json package-lock.json; do
        git cat-file blob "$revision:build/toolchain/$consumer/$file" > "$work/expected"
        cmp "$work/expected" "$tools/$consumer/$file"
    done
done
# En Git Bash los procesos nativos reciben rutas compatibles con Windows.
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*)
        node=$(cygpath -am -- "$node")
        tools=$(cygpath -am -- "$tools")
        work_native=$(cygpath -am -- "$work")
        ;;
    *) work_native=$work ;;
esac
"$python" -B build/roku/verify_component_boundaries.py --revision "$revision"
"$python" -B build/roku/prepare_sources.py --revision "$revision" \
    --profile development-flat-replay --proof "$work_native/source-receipt.json" "$work_native/source"
"$node" build/roku/compile_sources.mjs --independent-revision "$revision" \
    --toolchain "$tools/bsc"
"$node" build/roku/compile_sources.mjs --source "$work_native/source" --toolchain "$tools/bsc"
brs_cli=$tools/brs/node_modules/brs/bin/cli.js
# El host se comprueba por objetos Git, no mediante el árbol plano transitorio.
"$node" build/roku-only/node/run_embedded_library_bootstrap.mjs "$brs_cli" green --revision "$revision"
printf '%s\n' 'Directed Roku bootstrap checks passed (separate host cohort)'
# Portal conserva sus fuentes de biblioteca, sin la proyección transitoria.
portal_source=$work/portal
mkdir -p "$portal_source/components/MainScene" "$portal_source/source/PortalService" "$portal_source/source/WatchPersistence"
for member in components/MainScene/MainScene.brs components/MainScene/PortalRetrySchedule.brs \
    source/ChannelUtilities.brs source/PortalService/PortalSessionState.brs source/AppTitleVersionLabel.brs \
    components/MainScene/SceneOverlayNavigation.brs source/WatchPersistence/WatchPersistenceContext.brs manifest; do
    git cat-file blob "$revision:xupertv-lib/src/$member" > "$portal_source/$member"
done
"$node" tests/roku/run_portal_activation_owner.mjs "$brs_cli" "$work_native/portal" green
printf '%s\n' 'Directed Roku Portal activation checks passed (separate library cohort)'
"$node" build/roku-only/node/run_owned_cold_startup.mjs "$work_native/portal" "$brs_cli" ack
"$node" build/roku-only/node/run_owned_cold_startup.mjs "$work_native/portal" "$brs_cli" scope-recovery
printf '%s\n' 'Directed Roku library handoff checks passed (separate library cohort)'
"$node" build/roku-only/node/run_bundled_portal_resource.mjs "$brs_cli" "$work_native/portal/source/PortalService/PortalSessionState.brs" green
"$node" build/roku-only/node/run_portal_activation_code.mjs "$brs_cli" "$work_native/portal" green
for phase in boundary-green signal-owner cooldown-storage-green boxed-code-green boxed-code-native; do
    "$node" build/roku-only/node/run_portal_scene_recovery.mjs "$brs_cli" "$work_native/source" "$phase"
done
"$node" build/roku-only/node/run_portal_retry_rearm.mjs "$brs_cli" "$work_native/portal/components/MainScene/PortalRetrySchedule.brs" access-green
printf '%s\n' 'Directed Roku Portal resource and access checks passed (separate library cohort)'
# Esta cohorte dirigida se informa aparte del replay general.
run_directed() {
    printf 'Directed Roku regression: %s (%s)\n' "$1" "$2"
    "$node" "build/roku-only/node/$1.mjs" "$work_native/source" "$brs_cli" "$2"
}
# Las vistas auxiliares conservan el dueño sin recargar Home por avisos retirados.
run_directed run_scene_overlay_navigation green
run_directed run_scene_overlay_navigation reset-green
run_directed run_scene_overlay_navigation settings-green
run_directed run_scene_overlay_resume green
run_directed run_scene_context_diagnostic green
run_directed run_catalog_overlay_focus green
run_directed run_startup_timer_owner green
run_directed run_settings_device_presentation green
run_directed run_settings_sidebar green
run_directed run_settings_visual green
run_directed run_shared_visual_widgets green
run_directed run_settings_storage_diagnostic green
run_directed run_settings_audio_preference green
run_directed run_settings_seek_preference green
run_directed run_settings_subtitle_presentation green
run_directed run_settings_screen_preference green
run_directed run_settings_vod_quality green
run_directed run_settings_vod_resume green
run_directed run_temporary_cache_action green
run_directed run_settings_runtime_observation green
run_directed run_debug_screen_interaction green
run_directed run_debug_screen_interaction reset-green
run_directed run_home_header_geometry green
run_directed run_catalog_rail_compact green
run_directed run_catalog_rail_compact shelf-green
run_directed run_catalog_rail_compact settings-green
run_directed run_catalog_rectangular_focus green
run_directed run_catalog_rectangular_focus search-identity
run_directed run_grid_direction after
run_directed run_grid_direction embedded-preview
run_directed run_live_catalog_layout green
run_directed run_home_hardware_summary green
run_directed run_live_overlay_focus green
run_directed run_live_screen_owner green
run_directed run_vod_detail_screen_owner green
run_directed run_catalog_screen_owner green
run_directed run_catalog_screen_owner wire
run_directed run_catalog_page_identity green
"$node" build/roku-only/node/run_vod_portal_context_journey.mjs "$work_native/source" "$brs_cli"
printf '%s\n' 'Directed Roku Portal catalog journey passed (separate cohort)'
run_directed run_vod_detail_context_journey green
run_directed run_catalog_page_probe green
run_directed run_live_preview_owner green
run_directed run_live_preview_owner dialog-owner-green
run_directed run_live_preview_owner design-focus-green
run_directed run_live_preview_owner navigation-owner-green
run_directed run_live_remote_navigation guide-focus-green
run_directed run_catalog_viewport after
run_directed run_category_rail_layout rectangular-green
"$node" build/roku-only/node/run_settings_connection.mjs "$brs_cli" "$work_native/source/components/SettingsScreen/SettingsScreen.brs" refresh
run_directed run_settings_preference_lifecycle green
run_directed run_settings_preference_lifecycle terminal-green
run_directed run_settings_storage green
run_directed run_favorite_scope green
run_directed run_favorite_storage green
run_directed run_vod_favorites green
run_directed run_vod_favorites live-descriptor-green
run_directed run_vod_favorites preservation-green
run_directed run_vod_favorites home-green
run_directed run_vod_favorites recent-live-green
run_directed run_vod_favorites direct-key-green
run_directed run_vod_favorites storage-green
run_directed run_vod_favorites storage-owner-green
run_directed run_vod_favorites overview-green
run_directed run_vod_favorites overview-focus-green
run_directed run_vod_favorites overview-read-green
run_directed run_vod_favorites overview-filter-green
run_directed run_vod_favorites overview-single-green
run_directed run_vod_favorites overview-options-green
run_directed run_parental_pin_persistence green
run_directed run_parental_pin_lock green
run_directed run_parental_pin_lock attempt-owner-green
run_directed run_live_item_observer_owner green
run_directed run_live_channel_schema green
run_directed run_live_last_channel_owner green
run_directed run_live_last_channel_owner history-green
run_directed run_live_last_channel_owner direct-green
run_directed run_live_recovery_transition direct-green
run_directed run_live_warm_origin_retry watchdog
run_directed run_last_live_scope green
run_directed run_last_live_scope storage-green
run_directed run_last_live_scope owner-green
run_directed run_playback_status_projection foreground-green
run_directed run_spinner_viewport green
run_directed run_live_vod_recovery_scope green
run_directed run_vod_first_error green
run_directed run_video_format_owner finished-green
run_directed run_scoped_codec_cache green
run_directed run_grid_probe_result scope
run_directed run_grid_codec_timer done-green
run_directed run_vod_watchdog mature-recovery-green
run_directed run_vod_watchdog first-advance-green
run_directed run_vod_resume_osd green
run_directed run_vod_watchdog buffer-position-green
run_directed run_vod_watchdog seek-before-buffer-green
run_directed run_finite_seek observed-green
run_directed run_playback_status_projection rebuffer-green
run_directed run_playback_status_projection percentage-green
run_directed run_video_position_owner persist-owner
run_directed run_vod_watch_progress green
run_directed run_vod_duration_owner green
run_directed run_watch_progress_storage green
run_directed run_watch_track_persistence green
run_directed run_vod_watch_tracks green
run_directed run_playing_notice finished-handoff
run_directed run_vod_resume_choice green
run_directed run_vod_control_focus green
run_directed run_vod_seek_intent green
run_directed run_vod_seek_intent geometry-green
run_directed run_vod_seek_burst green
run_directed run_vod_seek_burst interval-green
run_directed run_vod_pause_ownership green
run_directed run_transport_guard renderer-state-green
run_directed run_vod_unknown deferred-rejected-green
run_directed run_vod_return_origin green
run_directed run_vod_retained_pause green
run_directed run_vod_retained_detail green
run_directed run_vod_mini_viewport green
run_directed run_retained_viewport_lifecycle green
run_directed run_retained_episode_list green
run_directed run_retained_episode_list retained-identity-green
run_directed run_retained_episode_list retained-dialog-green
run_directed run_composite_vod_journey green
run_directed run_vod_episode_navigation green
run_directed run_vod_episode_navigation auto-immediate
run_directed run_vod_episode_navigation near-end-green
run_directed run_vod_episode_navigation episode-modal-green
run_directed run_vod_near_end_notice green
run_directed run_vod_near_end_notice rebuffer-green
run_directed run_vod_next_episode_preference green
run_directed run_vod_watch_scope green
run_directed run_portal_session_storage green
run_directed run_portal_session_storage reset-green
run_directed run_portal_json_controls green
run_directed run_provider_local_context green
run_directed run_provider_local_context readback-green
run_directed run_provider_local_context snapshot-green
run_directed run_watch_retention green
run_directed run_portal_stored_session shape
run_directed run_portal_stored_session allocation
run_directed run_home_continue_watching green
run_directed run_home_continue_watching overview-return
run_directed run_home_continue_watching legacy-descriptor-green
run_directed run_home_continue_watching remove-progress
run_directed run_home_progress_readback green
run_directed run_home_continue_watching overview-options-green
run_directed run_search_screen_owner green
run_directed run_search_codec_recovery green
run_directed run_search_scenegraph_journey green
run_directed run_episodic_persistence_journey green
run_directed run_episodic_persistence_journey boundary-green
run_directed run_search_navigation_restore green
run_directed run_search_navigation_restore provider-context-green
run_directed run_search_navigation_restore inflight
run_directed run_search_navigation_restore keyboard-confirmation-green
run_directed run_search_scope_return green
run_directed run_vod_progress_projection green
run_directed run_episode_observer_owner green
printf '%s\n' 'Directed Roku registration response ownership'
"$node" build/roku-only/node/run_portal_setup_ownership.mjs "$brs_cli" \
    "$work_native/source/components/MainScene/MainScene.brs" decoded-registration
"$node" build/roku-only/node/run_portal_setup_ownership.mjs "$brs_cli" \
    "$work_native/source/components/MainScene/MainScene.brs" registration-green
"$node" build/roku-only/node/run_portal_setup_ownership.mjs "$brs_cli" \
    "$work_native/source/components/MainScene/MainScene.brs" setup-keys
"$node" build/roku-only/node/run_portal_stale_recovery.mjs "$brs_cli" \
    "$work_native/source/components/MainScene/MainScene.brs" terminal-denial
"$node" build/roku-only/node/run_portal_stale_recovery.mjs "$brs_cli" \
    "$work_native/source/components/MainScene/MainScene.brs" backoff-cycle-green
printf '%s\n' 'Directed Roku catalog continuation: restricted later page'
"$node" build/roku-only/node/run_search_result_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" blocked-later-page-green
printf '%s\n' 'Directed Roku Portal search observer retirement'
"$node" build/roku-only/node/run_search_result_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" retirement-green
printf '%s\n' 'Directed Roku first-page partial recovery'
"$node" build/roku-only/node/run_search_result_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" partial-group-green
"$node" build/roku-only/node/run_search_result_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" openable-id-green
"$node" build/roku-only/node/run_search_result_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" admission-boundary-green
"$node" build/roku-only/node/run_search_result_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" search-envelope-green
run_directed run_catalog_poster_shape episode-art-green
run_directed run_catalog_poster_shape nested-art-green
"$node" build/roku-only/node/run_vod_badge_layout.mjs "$brs_cli" bounded-green
"$node" build/roku-only/node/run_vod_metadata.mjs "$brs_cli" genre-green
"$node" build/roku-only/node/run_vod_metadata.mjs "$brs_cli" genre-malformed-green
run_directed run_vod_season_ids artwork-green
run_directed run_vod_season_ids art-chain-green
run_directed run_vod_season_ids search-composite
run_directed run_vod_season_ids season-order-green
run_directed run_vod_season_ids season-identity
run_directed run_vod_season_ids episode-order
run_directed run_vod_season_ids horizontal-rail
run_directed run_vod_season_ids metadata-cache
run_directed run_vod_season_ids detail-inflight-green
run_directed run_vod_detail_title green
run_directed run_vod_detail_title episode-cards
run_directed run_vod_detail_title episode-compact
run_directed run_vod_detail_title series-resume
run_directed run_vod_detail_title detail-rail
run_directed run_vod_detail_title episode-progress
run_directed run_vod_detail_title cinematic-movie
run_directed run_vod_detail_title technical-season-labels
run_directed run_vod_detail_title detail-favorites
run_directed run_vod_detail_title related-movies
"$node" build/roku-only/run_vod_detail_owner_probe.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" direct-admission
run_directed run_history_list_identity series-pair
run_directed run_history_list_identity scope
run_directed run_history_list_identity descriptor
run_directed run_history_list_identity legacy-restrictions
run_directed run_history_list_identity restriction-contract
run_directed run_history_list_identity confirmed-live
run_directed run_history_list_identity confirmed-storage-green
run_directed run_history_list_identity owner-green
run_directed run_history_list_identity artwork-restart-green
run_directed run_history_list_identity history-filter-green
run_directed run_history_list_identity read-recovery-green
run_directed run_history_list_identity storage-artwork-green
run_directed run_history_list_identity overlay-history-green
run_directed run_history_artwork_hydration green
run_directed run_history_artwork_hydration cold-green
run_directed run_history_artwork_hydration vod-green
run_directed run_history_artwork_hydration vod-type-green
run_directed run_history_artwork_hydration envelope-green
run_directed run_history_artwork_hydration owned-envelope-green
run_directed run_history_artwork_hydration outer-artwork-green
run_directed run_history_artwork_hydration parent-pair-green
run_directed run_history_artwork_hydration queue-green
run_directed run_history_artwork_hydration return-green
run_directed run_catalog_state_view green
run_directed run_grid_artwork_state green
run_directed run_live_artwork_ownership green
run_directed run_catalog_cache green
run_directed run_live_catalog_scope green
run_directed run_vod_page_cache green
run_directed run_catalog_row_scope green
"$node" build/roku-only/run_live_category_owner.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" empty-cache-green
run_directed run_live_catalog_row_scope green
run_directed run_live_catalog_row_scope mixed-admission-green
run_directed run_live_catalog_row_scope column-provider-green
run_directed run_season_row_scope green
run_directed run_catalog_context_retirement green
run_directed run_vod_detail_poster green
run_directed run_vod_detail_poster reuse
run_directed run_vod_detail_poster deadline
"$node" build/roku-only/node/run_vod_detail_loading.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs"
run_directed run_episode_artwork_state green
run_directed run_episode_artwork_state art-chain-load
printf '%s\n' 'Directed Roku grouped recommendations'
"$node" build/roku-only/node/run_vod_partial_page.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" recommend-green
printf '%s\n' 'Directed Roku catalog observer retirement'
"$node" build/roku-only/node/run_vod_partial_page.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" lifecycle-green
"$node" build/roku-only/node/run_vod_partial_page.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" identity-green
"$node" build/roku-only/node/run_vod_partial_page.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" mixed-recovery-green
"$node" build/roku-only/node/run_vod_partial_page.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" total-contract-green
"$node" build/roku-only/node/run_vod_partial_page.mjs "$brs_cli" \
    "$work_native/source/components/HomeScreen/HomeScreen.brs" nav-retry-green
run_directed run_subtitle_lifecycle cache-green
run_directed run_subtitle_lifecycle bounded-cache-green
run_directed run_subtitle_lifecycle encoding-green
run_directed run_subtitle_lifecycle pending-clock-green
run_directed run_subtitle_lifecycle seek-clock-green
run_directed run_subtitle_lifecycle native-reset-green
run_directed run_subtitle_lifecycle cycle-owner-green
run_directed run_subtitle_lifecycle caption-roster-green
run_directed run_subtitle_overlap green
run_directed run_subtitle_payload green
run_directed run_caption_clock green
run_directed run_caption_seek_clock green
run_directed run_subtitle_selection green
run_directed run_subtitle_selection index-alias-green
run_directed run_subtitle_selection terminal-green
run_directed run_subtitle_status allocation-green
run_directed run_subtitle_status encoding-green
run_directed run_subtitle_status body-budget-green
run_directed run_subtitle_status deadline-green
run_directed run_audio_menu_format green
run_directed run_native_audio_request route-green
run_directed run_native_audio_request menu-green
run_directed run_native_audio_request ownership-green
run_directed run_audio_tracks_owner effective-green
run_directed run_audio_tracks_owner restore-green
run_directed run_audio_tracks_owner roster-confirmation-green
run_directed run_audio_tracks_owner override-green
run_directed run_audio_language_preference green
run_directed run_dynamic_audio_inventory green
run_directed run_dynamic_audio_inventory index-alias-green
run_directed run_dynamic_audio_inventory terminal-green
run_directed run_vod_ts_audio_preference green
run_directed run_native_audio_preference_entry green
run_directed run_native_audio_preference_entry terminal-green
run_directed run_native_audio_preference_entry numeric-green
run_directed run_ts_audio_roster anchor-green
run_directed run_terminal_video_renewal handoff
run_directed run_terminal_video_renewal context
run_directed run_terminal_video_renewal state-rejection-green
run_directed run_vod_terminal_error home-retry
run_directed run_vod_terminal_error history-art-green
run_directed run_vod_terminal_error retry-context-green
run_directed run_vod_format_help focus-green
run_directed run_vod_format_help four-k-help
run_directed run_vod_format_help denial-green
run_directed run_caption_roster green
run_directed run_caption_roster restore-green
run_directed run_caption_roster regional-green
run_directed run_caption_roster roster-confirmation-green
run_directed run_caption_roster override-green
run_directed run_caption_roster retired-green
run_directed run_caption_switch owner-green
run_directed run_caption_dedup green
run_directed run_vod_menu_readiness episode-transition
run_directed run_vod_menu_readiness caption-owner-green
run_directed run_codec_identity green
run_directed run_codec_identity malformed-green
run_directed run_codec_metadata_conflict green
run_directed run_vod_track_number green
run_directed run_vod_dimension_evidence green
run_directed run_avc_capability_evidence green
run_directed run_vod_score_capability green
run_directed run_vod_score_capability hevc-conflict-green
run_directed run_initial_native_priority quality-green
run_directed run_vod_variant_height other-codec-green
run_directed run_player_menu_rows caption-summary-green
run_directed run_player_menu_rows direct-live-green
run_directed run_player_menu_rows effective-summary-green
run_directed run_player_menu_rows episode-navigation
run_directed run_player_menu_owner green
run_directed run_player_menu_focus green
run_directed run_player_options panel-green
run_directed run_player_options badge-green
run_directed run_caption_off_badge green
run_directed run_subtitle_presentation_preferences green
run_directed run_player_options episode-action
printf '%s\n' 'Directed Roku ownership and recovery checks passed (separate from session replay)'
XPR_NODE_EXE=$node XPR_ROKU_SOURCE_ROOT=$work_native/source \
    XPR_SCENEGRAPH_ADAPTER=on coverage=off tools=$tools results=$work_native/results \
    bash tests/roku/replay_sessions.sh
printf '%s\n' 'Roku source and synthetic replay verified; physical and package NOT_RUN'
