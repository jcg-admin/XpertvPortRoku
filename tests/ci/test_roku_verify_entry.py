"""Comprueba la orquestación Roku POSIX con intérpretes controlados."""

import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
import unittest


ROOT = Path(__file__).resolve().parents[2]
BOOTSTRAP = "run_embedded_library_bootstrap.mjs"
PORTAL_ACTIVATION = "run_portal_activation_owner.mjs"
LIBRARY_HANDOFF = "run_owned_cold_startup.mjs"
PORTAL_CATALOG_JOURNEY = "run_vod_portal_context_journey.mjs"
VOD_DETAIL_CONTEXT = "run_vod_detail_context_journey.mjs"
CATALOG_PAGE_PROBE = "run_catalog_page_probe.mjs"
VOD_TERMINAL_ERROR = "run_vod_terminal_error.mjs"
PORTAL_PREFLIGHTS = [
    "run_bundled_portal_resource.mjs green",
    "run_portal_activation_code.mjs green",
    "run_portal_scene_recovery.mjs boundary-green",
    "run_portal_scene_recovery.mjs signal-owner",
    "run_portal_scene_recovery.mjs cooldown-storage-green",
    "run_portal_scene_recovery.mjs boxed-code-green",
    "run_portal_scene_recovery.mjs boxed-code-native",
    "run_portal_retry_rearm.mjs access-green",
]
RUNNERS = (
    ("run_scene_overlay_navigation.mjs", "green"),
    ("run_scene_overlay_navigation.mjs", "reset-green"),
    ("run_scene_overlay_navigation.mjs", "settings-green"),
    ("run_scene_overlay_resume.mjs", "green"),
    ("run_scene_context_diagnostic.mjs", "green"),
    ("run_catalog_overlay_focus.mjs", "green"),
    ("run_startup_timer_owner.mjs", "green"),
    ("run_settings_device_presentation.mjs", "green"),
    ("run_settings_sidebar.mjs", "green"),
    ("run_settings_visual.mjs", "green"),
    ("run_shared_visual_widgets.mjs", "green"),
    ("run_settings_storage_diagnostic.mjs", "green"),
    ("run_settings_audio_preference.mjs", "green"),
    ("run_settings_seek_preference.mjs", "green"),
    ("run_settings_subtitle_presentation.mjs", "green"),
    ("run_settings_screen_preference.mjs", "green"),
    ("run_settings_vod_quality.mjs", "green"),
    ("run_settings_vod_resume.mjs", "green"),
    ("run_temporary_cache_action.mjs", "green"),
    ("run_settings_runtime_observation.mjs", "green"),
    ("run_debug_screen_interaction.mjs", "green"),
    ("run_debug_screen_interaction.mjs", "reset-green"),
    ("run_home_header_geometry.mjs", "green"),
    ("run_catalog_rail_compact.mjs", "green"),
    ("run_catalog_rail_compact.mjs", "shelf-green"),
    ("run_catalog_rail_compact.mjs", "settings-green"),
    ("run_catalog_rectangular_focus.mjs", "green"),
    ("run_catalog_rectangular_focus.mjs", "search-identity"),
    ("run_grid_direction.mjs", "after"),
    ("run_grid_direction.mjs", "embedded-preview"),
    ("run_live_catalog_layout.mjs", "green"),
    ("run_home_hardware_summary.mjs", "green"),
    ("run_live_overlay_focus.mjs", "green"),
    ("run_live_screen_owner.mjs", "green"),
    ("run_vod_detail_screen_owner.mjs", "green"),
    ("run_catalog_screen_owner.mjs", "green"),
    ("run_catalog_screen_owner.mjs", "wire"),
    ("run_catalog_page_identity.mjs", "green"),
    (PORTAL_CATALOG_JOURNEY, "journey"),
    (VOD_DETAIL_CONTEXT, "green"),
    (CATALOG_PAGE_PROBE, "green"),
    ("run_live_preview_owner.mjs", "green"),
    ("run_live_preview_owner.mjs", "dialog-owner-green"),
    ("run_live_preview_owner.mjs", "design-focus-green"),
    ("run_live_preview_owner.mjs", "navigation-owner-green"),
    ("run_live_remote_navigation.mjs", "guide-focus-green"),
    ("run_catalog_viewport.mjs", "after"),
    ("run_category_rail_layout.mjs", "rectangular-green"),
    ("run_settings_connection.mjs", "refresh"),
    ("run_settings_preference_lifecycle.mjs", "green"),
    ("run_settings_preference_lifecycle.mjs", "terminal-green"),
    ("run_settings_storage.mjs", "green"),
    ("run_favorite_scope.mjs", "green"),
    ("run_favorite_storage.mjs", "green"),
    ("run_vod_favorites.mjs", "green"),
    ("run_vod_favorites.mjs", "live-descriptor-green"),
    ("run_vod_favorites.mjs", "preservation-green"),
    ("run_vod_favorites.mjs", "home-green"),
    ("run_vod_favorites.mjs", "recent-live-green"),
    ("run_vod_favorites.mjs", "direct-key-green"),
    ("run_vod_favorites.mjs", "storage-green"),
    ("run_vod_favorites.mjs", "storage-owner-green"),
    ("run_vod_favorites.mjs", "overview-green"),
    ("run_vod_favorites.mjs", "overview-focus-green"),
    ("run_vod_favorites.mjs", "overview-read-green"),
    ("run_vod_favorites.mjs", "overview-filter-green"),
    ("run_vod_favorites.mjs", "overview-single-green"),
    ("run_vod_favorites.mjs", "overview-options-green"),
    ("run_parental_pin_persistence.mjs", "green"),
    ("run_parental_pin_lock.mjs", "green"),
    ("run_parental_pin_lock.mjs", "attempt-owner-green"),
    ("run_live_item_observer_owner.mjs", "green"),
    ("run_live_channel_schema.mjs", "green"),
    ("run_live_last_channel_owner.mjs", "green"),
    ("run_live_last_channel_owner.mjs", "history-green"),
    ("run_live_last_channel_owner.mjs", "direct-green"),
    ("run_live_recovery_transition.mjs", "direct-green"),
    ("run_live_warm_origin_retry.mjs", "watchdog"),
    ("run_last_live_scope.mjs", "green"),
    ("run_last_live_scope.mjs", "storage-green"),
    ("run_last_live_scope.mjs", "owner-green"),
    ("run_playback_status_projection.mjs", "foreground-green"),
    ("run_spinner_viewport.mjs", "green"),
    ("run_live_vod_recovery_scope.mjs", "green"),
    ("run_vod_first_error.mjs", "green"),
    ("run_video_format_owner.mjs", "finished-green"),
    ("run_scoped_codec_cache.mjs", "green"),
    ("run_grid_probe_result.mjs", "scope"),
    ("run_grid_codec_timer.mjs", "done-green"),
    ("run_vod_watchdog.mjs", "mature-recovery-green"),
    ("run_vod_watchdog.mjs", "first-advance-green"),
    ("run_vod_resume_osd.mjs", "green"),
    ("run_vod_watchdog.mjs", "buffer-position-green"),
    ("run_vod_watchdog.mjs", "seek-before-buffer-green"),
    ("run_finite_seek.mjs", "observed-green"),
    ("run_playback_status_projection.mjs", "rebuffer-green"),
    ("run_playback_status_projection.mjs", "percentage-green"),
    ("run_video_position_owner.mjs", "persist-owner"),
    ("run_vod_watch_progress.mjs", "green"),
    ("run_vod_duration_owner.mjs", "green"),
    ("run_watch_progress_storage.mjs", "green"),
    ("run_watch_track_persistence.mjs", "green"),
    ("run_vod_watch_tracks.mjs", "green"),
    ("run_playing_notice.mjs", "finished-handoff"),
    ("run_vod_resume_choice.mjs", "green"),
    ("run_vod_control_focus.mjs", "green"),
    ("run_vod_seek_intent.mjs", "green"),
    ("run_vod_seek_intent.mjs", "geometry-green"),
    ("run_vod_seek_burst.mjs", "green"),
    ("run_vod_seek_burst.mjs", "interval-green"),
    ("run_vod_pause_ownership.mjs", "green"),
    ("run_transport_guard.mjs", "renderer-state-green"),
    ("run_vod_unknown.mjs", "deferred-rejected-green"),
    ("run_vod_return_origin.mjs", "green"),
    ("run_vod_retained_pause.mjs", "green"),
    ("run_vod_retained_detail.mjs", "green"),
    ("run_vod_mini_viewport.mjs", "green"),
    ("run_retained_viewport_lifecycle.mjs", "green"),
    ("run_retained_episode_list.mjs", "green"),
    ("run_retained_episode_list.mjs", "retained-identity-green"),
    ("run_retained_episode_list.mjs", "retained-dialog-green"),
    ("run_composite_vod_journey.mjs", "green"),
    ("run_vod_episode_navigation.mjs", "green"),
    ("run_vod_episode_navigation.mjs", "auto-immediate"),
    ("run_vod_episode_navigation.mjs", "near-end-green"),
    ("run_vod_episode_navigation.mjs", "episode-modal-green"),
    ("run_vod_near_end_notice.mjs", "green"),
    ("run_vod_near_end_notice.mjs", "rebuffer-green"),
    ("run_vod_next_episode_preference.mjs", "green"),
    ("run_vod_watch_scope.mjs", "green"),
    ("run_portal_session_storage.mjs", "green"),
    ("run_portal_session_storage.mjs", "reset-green"),
    ("run_portal_json_controls.mjs", "green"),
    ("run_provider_local_context.mjs", "green"),
    ("run_provider_local_context.mjs", "readback-green"),
    ("run_provider_local_context.mjs", "snapshot-green"),
    ("run_watch_retention.mjs", "green"),
    ("run_portal_stored_session.mjs", "shape"),
    ("run_portal_stored_session.mjs", "allocation"),
    ("run_home_continue_watching.mjs", "green"),
    ("run_home_continue_watching.mjs", "overview-return"),
    ("run_home_continue_watching.mjs", "legacy-descriptor-green"),
    ("run_home_continue_watching.mjs", "remove-progress"),
    ("run_home_progress_readback.mjs", "green"),
    ("run_home_continue_watching.mjs", "overview-options-green"),
    ("run_search_screen_owner.mjs", "green"),
    ("run_search_codec_recovery.mjs", "green"),
    ("run_search_scenegraph_journey.mjs", "green"),
    ("run_episodic_persistence_journey.mjs", "green"),
    ("run_episodic_persistence_journey.mjs", "boundary-green"),
    ("run_search_navigation_restore.mjs", "green"),
    ("run_search_navigation_restore.mjs", "provider-context-green"),
    ("run_search_navigation_restore.mjs", "inflight"),
    ("run_search_navigation_restore.mjs", "keyboard-confirmation-green"),
    ("run_search_scope_return.mjs", "green"),
    ("run_vod_progress_projection.mjs", "green"),
    ("run_episode_observer_owner.mjs", "green"),
    ("run_portal_setup_ownership.mjs", "decoded-registration"),
    ("run_portal_setup_ownership.mjs", "registration-green"),
    ("run_portal_setup_ownership.mjs", "setup-keys"),
    ("run_portal_stale_recovery.mjs", "terminal-denial"),
    ("run_portal_stale_recovery.mjs", "backoff-cycle-green"),
    ("run_search_result_owner.mjs", "blocked-later-page-green"),
    ("run_search_result_owner.mjs", "retirement-green"),
    ("run_search_result_owner.mjs", "partial-group-green"),
    ("run_search_result_owner.mjs", "openable-id-green"),
    ("run_search_result_owner.mjs", "admission-boundary-green"),
    ("run_search_result_owner.mjs", "search-envelope-green"),
    ("run_catalog_poster_shape.mjs", "episode-art-green"),
    ("run_catalog_poster_shape.mjs", "nested-art-green"),
    ("run_vod_badge_layout.mjs", "bounded-green"),
    ("run_vod_metadata.mjs", "genre-green"),
    ("run_vod_metadata.mjs", "genre-malformed-green"),
    ("run_vod_season_ids.mjs", "artwork-green"),
    ("run_vod_season_ids.mjs", "art-chain-green"),
    ("run_vod_season_ids.mjs", "search-composite"),
    ("run_vod_season_ids.mjs", "season-order-green"),
    ("run_vod_season_ids.mjs", "season-identity"),
    ("run_vod_season_ids.mjs", "episode-order"),
    ("run_vod_season_ids.mjs", "horizontal-rail"),
    ("run_vod_season_ids.mjs", "metadata-cache"),
    ("run_vod_season_ids.mjs", "detail-inflight-green"),
    ("run_vod_detail_title.mjs", "green"),
    ("run_vod_detail_title.mjs", "episode-cards"),
    ("run_vod_detail_title.mjs", "episode-compact"),
    ("run_vod_detail_title.mjs", "series-resume"),
    ("run_vod_detail_title.mjs", "detail-rail"),
    ("run_vod_detail_title.mjs", "episode-progress"),
    ("run_vod_detail_title.mjs", "cinematic-movie"),
    ("run_vod_detail_title.mjs", "technical-season-labels"),
    ("run_vod_detail_title.mjs", "detail-favorites"),
    ("run_vod_detail_title.mjs", "related-movies"),
    ("run_vod_detail_owner_probe.mjs", "direct-admission"),
    ("run_history_list_identity.mjs", "series-pair"),
    ("run_history_list_identity.mjs", "scope"),
    ("run_history_list_identity.mjs", "descriptor"),
    ("run_history_list_identity.mjs", "legacy-restrictions"),
    ("run_history_list_identity.mjs", "restriction-contract"),
    ("run_history_list_identity.mjs", "confirmed-live"),
    ("run_history_list_identity.mjs", "confirmed-storage-green"),
    ("run_history_list_identity.mjs", "owner-green"),
    ("run_history_list_identity.mjs", "artwork-restart-green"),
    ("run_history_list_identity.mjs", "history-filter-green"),
    ("run_history_list_identity.mjs", "read-recovery-green"),
    ("run_history_list_identity.mjs", "storage-artwork-green"),
    ("run_history_list_identity.mjs", "overlay-history-green"),
    ("run_history_artwork_hydration.mjs", "green"),
    ("run_history_artwork_hydration.mjs", "cold-green"),
    ("run_history_artwork_hydration.mjs", "vod-green"),
    ("run_history_artwork_hydration.mjs", "vod-type-green"),
    ("run_history_artwork_hydration.mjs", "envelope-green"),
    ("run_history_artwork_hydration.mjs", "owned-envelope-green"),
    ("run_history_artwork_hydration.mjs", "outer-artwork-green"),
    ("run_history_artwork_hydration.mjs", "parent-pair-green"),
    ("run_history_artwork_hydration.mjs", "queue-green"),
    ("run_history_artwork_hydration.mjs", "return-green"),
    ("run_catalog_state_view.mjs", "green"),
    ("run_grid_artwork_state.mjs", "green"),
    ("run_live_artwork_ownership.mjs", "green"),
    ("run_catalog_cache.mjs", "green"),
    ("run_live_catalog_scope.mjs", "green"),
    ("run_vod_page_cache.mjs", "green"),
    ("run_catalog_row_scope.mjs", "green"),
    ("run_live_category_owner.mjs", "empty-cache-green"),
    ("run_live_catalog_row_scope.mjs", "green"),
    ("run_live_catalog_row_scope.mjs", "mixed-admission-green"),
    ("run_live_catalog_row_scope.mjs", "column-provider-green"),
    ("run_season_row_scope.mjs", "green"),
    ("run_catalog_context_retirement.mjs", "green"),
    ("run_vod_detail_poster.mjs", "green"),
    ("run_vod_detail_poster.mjs", "reuse"),
    ("run_vod_detail_poster.mjs", "deadline"),
    ("run_vod_detail_loading.mjs", "green"),
    ("run_episode_artwork_state.mjs", "green"),
    ("run_episode_artwork_state.mjs", "art-chain-load"),
    ("run_vod_partial_page.mjs", "recommend-green"),
    ("run_vod_partial_page.mjs", "lifecycle-green"),
    ("run_vod_partial_page.mjs", "identity-green"),
    ("run_vod_partial_page.mjs", "mixed-recovery-green"),
    ("run_vod_partial_page.mjs", "total-contract-green"),
    ("run_vod_partial_page.mjs", "nav-retry-green"),
    ("run_subtitle_lifecycle.mjs", "cache-green"),
    ("run_subtitle_lifecycle.mjs", "bounded-cache-green"),
    ("run_subtitle_lifecycle.mjs", "encoding-green"),
    ("run_subtitle_lifecycle.mjs", "pending-clock-green"),
    ("run_subtitle_lifecycle.mjs", "seek-clock-green"),
    ("run_subtitle_lifecycle.mjs", "native-reset-green"),
    ("run_subtitle_lifecycle.mjs", "cycle-owner-green"),
    ("run_subtitle_lifecycle.mjs", "caption-roster-green"),
    ("run_subtitle_overlap.mjs", "green"),
    ("run_subtitle_payload.mjs", "green"),
    ("run_caption_clock.mjs", "green"),
    ("run_caption_seek_clock.mjs", "green"),
    ("run_subtitle_selection.mjs", "green"),
    ("run_subtitle_selection.mjs", "index-alias-green"),
    ("run_subtitle_selection.mjs", "terminal-green"),
    ("run_subtitle_status.mjs", "allocation-green"),
    ("run_subtitle_status.mjs", "encoding-green"),
    ("run_subtitle_status.mjs", "body-budget-green"),
    ("run_subtitle_status.mjs", "deadline-green"),
    ("run_audio_menu_format.mjs", "green"),
    ("run_native_audio_request.mjs", "route-green"),
    ("run_native_audio_request.mjs", "menu-green"),
    ("run_native_audio_request.mjs", "ownership-green"),
    ("run_audio_tracks_owner.mjs", "effective-green"),
    ("run_audio_tracks_owner.mjs", "restore-green"),
    ("run_audio_tracks_owner.mjs", "roster-confirmation-green"),
    ("run_audio_tracks_owner.mjs", "override-green"),
    ("run_audio_language_preference.mjs", "green"),
    ("run_dynamic_audio_inventory.mjs", "green"),
    ("run_dynamic_audio_inventory.mjs", "index-alias-green"),
    ("run_dynamic_audio_inventory.mjs", "terminal-green"),
    ("run_vod_ts_audio_preference.mjs", "green"),
    ("run_native_audio_preference_entry.mjs", "green"),
    ("run_native_audio_preference_entry.mjs", "terminal-green"),
    ("run_native_audio_preference_entry.mjs", "numeric-green"),
    ("run_ts_audio_roster.mjs", "anchor-green"),
    ("run_terminal_video_renewal.mjs", "handoff"),
    ("run_terminal_video_renewal.mjs", "context"),
    ("run_terminal_video_renewal.mjs", "state-rejection-green"),
    ("run_vod_terminal_error.mjs", "home-retry"),
    ("run_vod_terminal_error.mjs", "history-art-green"),
    (VOD_TERMINAL_ERROR, "retry-context-green"),
    ("run_vod_format_help.mjs", "focus-green"),
    ("run_vod_format_help.mjs", "four-k-help"),
    ("run_vod_format_help.mjs", "denial-green"),
    ("run_caption_roster.mjs", "green"),
    ("run_caption_roster.mjs", "restore-green"),
    ("run_caption_roster.mjs", "regional-green"),
    ("run_caption_roster.mjs", "roster-confirmation-green"),
    ("run_caption_roster.mjs", "override-green"),
    ("run_caption_roster.mjs", "retired-green"),
    ("run_caption_switch.mjs", "owner-green"),
    ("run_caption_dedup.mjs", "green"),
    ("run_vod_menu_readiness.mjs", "episode-transition"),
    ("run_vod_menu_readiness.mjs", "caption-owner-green"),
    ("run_codec_identity.mjs", "green"),
    ("run_codec_identity.mjs", "malformed-green"),
    ("run_codec_metadata_conflict.mjs", "green"),
    ("run_vod_track_number.mjs", "green"),
    ("run_vod_dimension_evidence.mjs", "green"),
    ("run_avc_capability_evidence.mjs", "green"),
    ("run_vod_score_capability.mjs", "green"),
    ("run_vod_score_capability.mjs", "hevc-conflict-green"),
    ("run_initial_native_priority.mjs", "quality-green"),
    ("run_vod_variant_height.mjs", "other-codec-green"),
    ("run_player_menu_rows.mjs", "caption-summary-green"),
    ("run_player_menu_rows.mjs", "direct-live-green"),
    ("run_player_menu_rows.mjs", "effective-summary-green"),
    ("run_player_menu_rows.mjs", "episode-navigation"),
    ("run_player_menu_owner.mjs", "green"),
    ("run_player_menu_focus.mjs", "green"),
    ("run_player_options.mjs", "panel-green"),
    ("run_player_options.mjs", "badge-green"),
    ("run_caption_off_badge.mjs", "green"),
    ("run_subtitle_presentation_preferences.mjs", "green"),
    ("run_player_options.mjs", "episode-action"),
)


@unittest.skipUnless(os.name == "posix" and shutil.which("sh") and shutil.which("git")
                     and shutil.which("bash"), "Requires executable POSIX fixtures")
class RokuVerifyEntryTest(unittest.TestCase):
    def setUp(self):
        work = TemporaryDirectory(prefix="roku verification fixture ")
        self.addCleanup(work.cleanup)
        self.work = Path(work.name)
        self.project = self.work / "checkout"
        self.project.mkdir()
        self.tools = self.work / "private tools"
        self.brs = self.tools / "brs/node_modules/brs/bin/cli.js"
        self.trace = self.work / "trace"
        self.write(self.brs, b"fixture CLI\n")
        for script in ("roku_verify.sh", "python_path.sh"):
            self.write(self.project / "build/ci" / script,
                       (ROOT / "build/ci" / script).read_bytes())
        for tool in ("bsc", "brs"):
            for name in ("package.json", "package-lock.json"):
                self.write(self.project / "build/toolchain" / tool / name, b"{}\n")
                self.write(self.tools / tool / name, b"{}\n")
        self.write(self.project / "xupertv-lib/src/components/MainScene/MainScene.brs", b"fixture scene\n")
        self.write(self.project / "xupertv-lib/src/components/MainScene/PortalRetrySchedule.brs", b"fixture retry\n")
        self.write(self.project / "xupertv-lib/src/source/PortalService/PortalSessionState.brs", b"fixture state\n")
        self.write(self.project / "xupertv-lib/src/source/ChannelUtilities.brs", b"fixture utilities\n")
        self.write(self.project / "xupertv-lib/src/source/AppTitleVersionLabel.brs", b"fixture title\n")
        self.write(self.project / "xupertv-lib/src/components/MainScene/SceneOverlayNavigation.brs", b"fixture overlay owner\n")
        self.write(self.project / "xupertv-lib/src/source/WatchPersistence/WatchPersistenceContext.brs", b"fixture watch scope\n")
        self.write(self.project / "xupertv-lib/src/manifest", b"fixture manifest\n")
        self.write(self.project / "tests/roku/replay_sessions.sh",
                   b'printf "replay\\n" >> "$TRACE"\n')
        self.node = self.write(self.work / "node", b"""#!/bin/sh
set -eu
case "$1" in
  --version) printf 'v22.16.0\\n' ;;
  build/roku/compile_sources.mjs) ;;
  build/roku-only/node/run_embedded_library_bootstrap.mjs)
    [ "$#" -eq 5 ] && [ "$2" = "$EXPECTED_BRS" ] && [ "$3" = green ] &&
        [ "$4" = --revision ] && [ "$5" = "$(git rev-parse --verify HEAD)" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$3" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  tests/roku/run_portal_activation_owner.mjs)
    [ "$#" -eq 4 ] && [ "$2" = "$EXPECTED_BRS" ] && [ "$4" = green ] || exit 2
    git cat-file blob HEAD:xupertv-lib/src/components/MainScene/MainScene.brs > "$3/expected"
    cmp "$3/expected" "$3/components/MainScene/MainScene.brs" || exit 2
    git cat-file blob HEAD:xupertv-lib/src/source/ChannelUtilities.brs > "$3/expected"
    cmp "$3/expected" "$3/source/ChannelUtilities.brs" || exit 2
    [ ! -e "$3/fixture-staged" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_owned_cold_startup.mjs)
    [ "$#" -eq 4 ] && [ "$3" = "$EXPECTED_BRS" ] && { [ "$4" = ack ] || [ "$4" = scope-recovery ]; } || exit 2
    for path in manifest source/AppTitleVersionLabel.brs components/MainScene/SceneOverlayNavigation.brs source/WatchPersistence/WatchPersistenceContext.brs components/MainScene/MainScene.brs; do
        git cat-file blob "HEAD:xupertv-lib/src/$path" | cmp - "$2/$path" || exit 2
    done
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_bundled_portal_resource.mjs|build/roku-only/node/run_portal_activation_code.mjs|build/roku-only/node/run_portal_retry_rearm.mjs)
    [ "$#" -eq 4 ] && [ "$2" = "$EXPECTED_BRS" ] && [ -e "$3" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_portal_scene_recovery.mjs)
    [ "$#" -eq 4 ] && [ "$2" = "$EXPECTED_BRS" ] && [ -f "$3/fixture-staged" ] || exit 2
    case "$4" in boundary-green|signal-owner|cooldown-storage-green|boxed-code-green|boxed-code-native) ;; *) exit 2 ;; esac
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_portal_setup_ownership.mjs|build/roku-only/node/run_portal_stale_recovery.mjs)
    [ "$#" -eq 4 ] && [ "$2" = "$EXPECTED_BRS" ] &&
        [ -f "${3%/components/MainScene/MainScene.brs}/fixture-staged" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_settings_connection.mjs)
    [ "$#" -eq 4 ] && [ "$2" = "$EXPECTED_BRS" ] &&
        [ -f "${3%/components/SettingsScreen/SettingsScreen.brs}/fixture-staged" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_vod_detail_loading.mjs)
    [ "$#" -eq 3 ] && [ "$2" = "$EXPECTED_BRS" ] &&
        [ -f "${3%/components/HomeScreen/HomeScreen.brs}/fixture-staged" ] || exit 2
    printf '%s %s\n' "${1##*/}" green >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_search_result_owner.mjs|build/roku-only/node/run_vod_partial_page.mjs|build/roku-only/run_vod_detail_owner_probe.mjs|build/roku-only/run_live_category_owner.mjs)
    [ "$#" -eq 4 ] && [ "$2" = "$EXPECTED_BRS" ] &&
        [ -f "${3%/components/HomeScreen/HomeScreen.brs}/fixture-staged" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_vod_badge_layout.mjs|build/roku-only/node/run_vod_metadata.mjs)
    [ "$#" -eq 3 ] && [ "$2" = "$EXPECTED_BRS" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$3" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_vod_portal_context_journey.mjs)
    [ "$#" -eq 3 ] && [ -f "$2/fixture-staged" ] && [ "$3" = "$EXPECTED_BRS" ] || exit 2
    printf '%s %s\\n' "${1##*/}" journey >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] || exit 7 ;;
  build/roku-only/node/run_*.mjs)
    [ "$#" -eq 4 ] && [ -f "$2/fixture-staged" ] && [ "$3" = "$EXPECTED_BRS" ] || exit 2
    printf '%s %s\\n' "${1##*/}" "$4" >> "$TRACE"
    [ "${1##*/}" != "$FAIL_RUNNER" ] && [ "${1##*/} $4" != "$FAIL_RUNNER" ] || exit 7 ;;
  *) exit 2 ;;
esac
""")
        self.python = self.write(self.work / "python", b"""#!/bin/sh
set -eu
if [ "$2" = build/roku/prepare_sources.py ]; then
    for stage do :; done
    mkdir -p "$stage"
    : > "$stage/fixture-staged"
fi
""")
        for exe in (self.node, self.python):
            exe.chmod(0o755)
        self.git("init", "-q")
        self.git("add", ".")
        self.git("commit", "-qm", "Prepare the CI contract fixture")

    def write(self, path, data):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        return path

    def git(self, *args):
        subprocess.run(
            ["git", "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
             "-c", "core.hooksPath=/dev/null", *args], cwd=self.project, check=True,
        )

    def run_verification(self, *, fail_runner=""):
        return subprocess.run(
            ["sh", "build/ci/roku_verify.sh", "--existing", str(self.tools)],
            cwd=self.project, capture_output=True, text=True, timeout=30,
            env=dict(os.environ, XPR_NODE_EXE=str(self.node), PYTHON=str(self.python),
                     TRACE=str(self.trace), EXPECTED_BRS=str(self.brs), FAIL_RUNNER=fail_runner),
        )

    def run_with_restore_cache(self, cache):
        npm = self.write(self.work / "npm", b'''#!/bin/sh
set -eu
if [ "$1" = --version ]; then
    printf '%s\\n' '10.9.2'
    exit 0
fi
while [ "$#" -gt 1 ]; do
    if [ "$1" = --cache ]; then
        printf '%s\\n' "$2" > "$TRACE"
        exit 19
    fi
    shift
done
exit 2
''')
        npm.chmod(0o755)
        result = subprocess.run(
            ["sh", "build/ci/roku_verify.sh", "--restore"],
            cwd=self.project, capture_output=True, text=True, timeout=30,
            env=dict(os.environ, XPR_NODE_EXE=str(self.node), PYTHON=str(self.python),
                     TRACE=str(self.trace), XPR_NPM_CACHE_DIR=str(cache)),
        )
        return result

    def test_restore_rejects_relative_cache_before_npm_install(self):
        result = self.run_with_restore_cache("relative cache")
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("Expected an absolute npm cache path", result.stderr)
        self.assertFalse(self.trace.exists())

    def test_restore_passes_absolute_cache_with_spaces_to_npm(self):
        cache = self.work / "shared cache"
        result = self.run_with_restore_cache(cache)
        self.assertEqual(result.returncode, 19, result.stderr)
        self.assertEqual(Path(self.trace.read_text().strip()), cache)

    def test_directed_checks_receive_same_flat_stage_and_run_before_replay(self):
        result = self.run_verification()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green", f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] + PORTAL_PREFLIGHTS +
                         [f"{name} {phase}" for name, phase in RUNNERS] + ["replay"])
        self.assertIn("Directed Roku bootstrap checks passed", result.stdout)
        self.assertIn("Directed Roku Portal activation checks passed", result.stdout)
        self.assertIn("Directed Roku Portal catalog journey passed", result.stdout)
        self.assertIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_directed_failure_stops_before_general_replay(self):
        fail_runner = RUNNERS[-1][0]
        stop = next(i for i, (name, _) in enumerate(RUNNERS) if name == fail_runner) + 1
        result = self.run_verification(fail_runner=fail_runner)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green", f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] + PORTAL_PREFLIGHTS +
                         [f"{name} {phase}" for name, phase in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_portal_catalog_journey_failure_stops_before_remaining_directed_and_replay(self):
        stop = next(i for i, (name, _) in enumerate(RUNNERS)
                    if name == PORTAL_CATALOG_JOURNEY) + 1
        result = self.run_verification(fail_runner=PORTAL_CATALOG_JOURNEY)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green",
                          f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] +
                         PORTAL_PREFLIGHTS + [f"{name} {phase}" for name, phase in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku Portal catalog journey passed", result.stdout)
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_vod_detail_context_failure_stops_before_remaining_directed_and_replay(self):
        stop = RUNNERS.index((VOD_DETAIL_CONTEXT, "green")) + 1
        result = self.run_verification(fail_runner=VOD_DETAIL_CONTEXT)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green",
                          f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] +
                         PORTAL_PREFLIGHTS + [f"{name} {phase}" for name, phase in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_catalog_page_probe_failure_stops_before_remaining_directed_and_replay(self):
        stop = RUNNERS.index((CATALOG_PAGE_PROBE, "green")) + 1
        result = self.run_verification(fail_runner=CATALOG_PAGE_PROBE)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green",
                          f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] +
                         PORTAL_PREFLIGHTS + [f"{name} {phase}" for name, phase in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_retry_context_failure_stops_before_remaining_directed_and_replay(self):
        phase = "retry-context-green"
        stop = RUNNERS.index((VOD_TERMINAL_ERROR, phase)) + 1
        result = self.run_verification(fail_runner=f"{VOD_TERMINAL_ERROR} {phase}")
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green",
                          f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] +
                         PORTAL_PREFLIGHTS + [f"{name} {mode}" for name, mode in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_history_parent_pair_failure_stops_before_replay(self):
        runner = "run_history_artwork_hydration.mjs"
        phase = "parent-pair-green"
        stop = RUNNERS.index((runner, phase)) + 1
        result = self.run_verification(fail_runner=f"{runner} {phase}")
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green",
                          f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] +
                         PORTAL_PREFLIGHTS + [f"{name} {mode}" for name, mode in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_related_movies_failure_stops_before_replay(self):
        runner = "run_vod_detail_title.mjs"
        phase = "related-movies"
        stop = RUNNERS.index((runner, phase)) + 1
        result = self.run_verification(fail_runner=f"{runner} {phase}")
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green",
                          f"{LIBRARY_HANDOFF} ack", f"{LIBRARY_HANDOFF} scope-recovery"] +
                         PORTAL_PREFLIGHTS + [f"{name} {mode}" for name, mode in RUNNERS[:stop]])
        self.assertNotIn("Directed Roku ownership and recovery checks passed", result.stdout)

    def test_bootstrap_failure_stops_before_flat_directed_and_replay(self):
        result = self.run_verification(fail_runner=BOOTSTRAP)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(), [f"{BOOTSTRAP} green"])
        self.assertNotIn("Directed Roku bootstrap checks passed", result.stdout)

    def test_portal_failure_stops_before_flat_directed_and_replay(self):
        result = self.run_verification(fail_runner=PORTAL_ACTIVATION)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green"])
        self.assertNotIn("Directed Roku Portal activation checks passed", result.stdout)


    def test_library_handoff_failure_stops_before_flat_directed_and_replay(self):
        result = self.run_verification(fail_runner=LIBRARY_HANDOFF)
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertEqual(self.trace.read_text().splitlines(),
                         [f"{BOOTSTRAP} green", f"{PORTAL_ACTIVATION} green", f"{LIBRARY_HANDOFF} ack"])
        self.assertNotIn("Directed Roku library handoff checks passed", result.stdout)
