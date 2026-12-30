"""Receta dirigida de transporte y progreso, sin emitir paquetes."""

from dataclasses import dataclass

from lab0010_qualification import digest, git_blob, require, run, write
from lab0011_qualification import validate_cases


NODE = "build/roku-only/node/"
TESTS = "tests/roku/"
SEEK_RED = "f36c305d0d18d4f6afeda8dc38d9d9bdbb17c658"
STATUS_RED = "5329dbbd72748208f5f587c63af1e67610cebdbe"
SEEK_LABELS = (
    "Short paused VOD forward avoids a non-forward seek",
    "Short VOD progress remains nonnegative and unchanged",
    "Long VOD retains its end guard",
    "Manual seeking does not change pause control",
    "Forward request remains separate from observed position and needs no popup",
    "Backward request preserves observed position and playing without a popup",
    "Boundary no-op does not move progress or issue feedback",
)
STATUS_LABELS = (
    *(f"{state} projects expected indicator and message" for state in
      ("loading", "buffering", "playing", "timeout", "error", "nocodec", "paused", "none")),
    "Embedded startup keeps only the rotating indicator",
    "Embedded buffering has no generic banner",
    "Fullscreen restores the active buffering label",
    "Returning to preview immediately removes the generic banner",
    "Preview still exposes a terminal error and stops animation",
    "buffering projects expected indicator and message",
    "buffering projects expected indicator and message",
    "Known pending VOD seek keeps spinner but no generic banner or hint",
    "buffering projects expected indicator and message",
    "buffering projects expected indicator and message",
    "buffering projects expected indicator and message",
    "recovering projects expected indicator and message",
    "timeout projects expected indicator and message",
    "buffering projects expected indicator and message",
)
PROGRESS_LABELS = (
    "Zero and first sample do not persist",
    "Owned advance persists one sample",
    "Write cadence remains bounded",
    "Zero preserves stored positive position",
    "New attempt cannot persist first sample",
    "Confirmed successor persists current position",
    "Route-like identities are not persisted",
    "No route metadata enters registry",
    "Fresh session reads exact title and series",
    "Same episode ID in another series does not match",
    "Invalid identity cannot retrieve progress",
    "Out-of-horizon record is not offered",
)

RESUME_LABELS = (
    "Exact explicit request resolves saved seconds",
    "Different title cannot consume earlier request",
    "Different season cannot consume earlier request",
    "A changed record cannot consume stale choice",
    "Retry is not explicit resume",
    "Stored progress offers choice without starting",
    "Only the containing Scene owns the native dialog",
    "Retirement removes both field observers before closure",
    "Continue sends one title-scoped request",
    "Repeated callback cannot start twice",
    "Restart sends no resume request",
    "Changing title revokes earlier choice",
    "Replacement retires both old observers",
    "Retired callback cannot consume successor",
    "Explicit retirement clears successor observers",
    "Observer registration failure cannot publish an unowned dialog",
    "Unavailable chooser keeps detail, focus and feedback",
    "Retry offers chooser again and clears notice",
    "Unavailable dialog allocation cannot restart saved content",
    "Unavailable containing Scene cannot restart saved content",
    "No saved progress still starts normally",
)


@dataclass(frozen=True)
class Cohort:
    runner: str
    fixture: str
    sources: tuple[str, ...]
    labels: tuple[str, ...]
    failures: tuple[str, ...]
    red: str | None
    phase: str


COHORTS = (
    Cohort(NODE + "run_finite_seek.mjs", NODE + "FiniteSeekFixture.brs",
           ("components/VideoPlayer/PlaybackTransportControls.brs",),
           SEEK_LABELS, SEEK_LABELS[4:6], SEEK_RED, "observed-"),
    Cohort(NODE + "run_playback_status_projection.mjs",
           NODE + "PlaybackStatusProjectionFixture.brs",
           ("components/VideoPlayer/PlaybackStatusProjection.brs",
            "components/VideoPlayer/VideoViewportLayout.brs",
            "components/VideoPlayer/VideoPlayer.xml",
            "components/VideoPlayer/PlaybackStatusOverlay.xml"),
           STATUS_LABELS, STATUS_LABELS[15:16], STATUS_RED, "rebuffer-"),
    Cohort(NODE + "run_vod_watch_progress.mjs", TESTS + "VodWatchProgressFixture.brs",
           ("components/VideoPlayer/vod/VodWatchProgress.brs",),
           PROGRESS_LABELS, (), None, ""),
    Cohort(NODE + "run_vod_resume_choice.mjs", TESTS + "VodResumeChoiceFixture.brs",
           ("components/VideoPlayer/vod/VodWatchProgress.brs",
            "components/HomeScreen/HomeScreen.brs",
            "components/VideoPlayer/VideoPlayer.xml",
            "components/VideoPlayer/VideoPlayer.brs"),
           RESUME_LABELS, (), None, ""),
)


def validate_cohort(raw, cohort, phase):
    validate_cases(raw, phase, cohort.labels, cohort.failures)


def playback_continuity(profile, scripts, good, red, node, brs, env):
    """Ejecuta arneses fijados y RED independientes con genealogía válida."""
    require(profile.red_revision == SEEK_RED, "Unexpected primary LAB-0012 RED")
    results = []
    input_hashes = {}
    recipe_inputs = {}
    for cohort in COHORTS:
        for name in (cohort.runner, cohort.fixture, TESTS + "check_value.brs",
                     NODE + "directed_brs.mjs"):
            if not (scripts / name).exists():
                write(scripts, name, git_blob(profile.source_revision, name, env))
            recipe_inputs[name] = digest(scripts / name)
        phases = []
        if cohort.red is not None:
            run("git", "--no-replace-objects", "-c", "protocol.allow=never",
                "merge-base", "--is-ancestor", cohort.red, profile.source_revision, env=env)
            phases.append(("red", cohort.red, red / cohort.red))
        phases.append(("green", profile.source_revision, good))
        for phase, revision, directory in phases:
            for name in cohort.sources:
                if not (directory / name).exists():
                    write(directory, name, git_blob(revision, "xupertv-lib/src/" + name, env))
            args = (cohort.phase + phase,) if cohort.phase else ()
            result = run(node, scripts / cohort.runner, directory, brs, *args, env=env)
            validate_cohort(result, cohort, phase)
            results.append(dict(runner=cohort.runner, phase=phase, revision=revision,
                                log=result.decode(),
                                pass_count=len(cohort.labels) -
                                (len(cohort.failures) if phase == "red" else 0),
                                fail_count=len(cohort.failures) if phase == "red" else 0))
            input_hashes[revision] = input_hashes.get(revision, {}) | {
                name: digest(directory / name) for name in cohort.sources
            }
    return dict(red_revision=profile.red_revision, red_fail=3, green_pass=62,
                logs=results, scope="Owned seek, loading, watch progress and explicit resume; physical NOT_RUN",
                recipe_inputs_sha256=recipe_inputs, source_inputs_sha256=input_hashes)
