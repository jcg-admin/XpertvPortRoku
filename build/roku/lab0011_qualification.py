"""Recetas fijas para analizar, seleccionar y activar subtítulos externos."""

import json
import re

from lab0010_qualification import digest, git_blob, require, run, write


RUNNER = "build/roku-only/node/run_subtitle_payload.mjs"
SELECTION_RUNNER = "build/roku-only/node/run_subtitle_selection.mjs"
FILES = (RUNNER, SELECTION_RUNNER, "build/roku-only/node/directed_brs.mjs",
         "tests/roku/SubtitlePayloadTests.brs", "tests/roku/SubtitleSelectionTests.brs",
         "tests/roku/check_value.brs")
PRODUCT = ("components/VideoPlayer/subtitles/SubtitleTask.brs",
           "components/VideoPlayer/subtitles/ApplicationSubtitles.brs",
           "components/VideoPlayer/subtitles/CaptionTrackSelection.brs",
           "source/ChannelUtilities.brs")
PAYLOAD_LABELS = (
    "WebVTT accepts minutes and seconds without hours",
    "WebVTT fractional time and cue payload are preserved",
    "Parsed WebVTT payload reaches the application caption and shadow",
    "WebVTT cue has a half-open end boundary",
    "WebVTT NOTE cannot become a caption",
    "WebVTT cue identifier preserves its visible cue",
    "WebVTT metadata blocks are never displayed",
    "Segmented WebVTT without timeline context is rejected",
    "Short clocks without WebVTT header remain invalid SRT",
    "SRT hours and fractional commas still parse",
)
SELECTION_LABELS = (
    "Identical language labels distinguish independent external tracks",
    "Distinct external labels never reveal source addresses",
    "Subtitle request reports loading rather than claiming display",
    "Pending selection is distinguished from an active cue roster",
    "Retired subtitle cannot fill cache or display",
    "A denied completion cannot publish otherwise valid captions",
    "Denied completion reports a sanitized error and refresh",
    "Owned successful completion becomes ready with actual overlay text",
    "Refresh reflects ready selection without changing playback position",
)
RED_FAILURES = tuple(PAYLOAD_LABELS[index] for index in (0, 1, 2, 4, 6, 7))
RED_SELECTION_FAILURES = tuple(SELECTION_LABELS[index] for index in (0, 2, 3, 5, 6, 7, 8))


def validate_cases(raw, phase, labels, failures):
    """Coteja identidad, orden y resultado de cada caso contra la receta."""
    require(phase in ("red", "green"), "Unknown subtitle qualification phase")
    rows = re.findall(rb"^(PASS|FAIL) (\{.*\})$", raw, flags=re.M)
    expected = (
        (b"FAIL" if phase == "red" and label in failures else b"PASS", label)
        for label in labels
    )
    observed = [(status, json.loads(row)["label"]) for status, row in rows]
    summaries = re.findall(rb"^FAILURES= *(\d+) *$", raw, flags=re.M)
    count = len(failures) if phase == "red" else 0
    require(observed == list(expected) and summaries == [str(count).encode()],
            "Unexpected native subtitle recovery assertions")


def validate_subtitle_payload(raw, phase):
    validate_cases(raw, phase, PAYLOAD_LABELS, RED_FAILURES)


def validate_subtitle_selection(raw, phase):
    validate_cases(raw, phase, SELECTION_LABELS, RED_SELECTION_FAILURES)


def native_subtitle_recovery(profile, sources, good, red, node, brs, env):
    """Materializa arnés del corte aprobado y fuentes de cada revisión exacta."""
    for path in FILES:
        write(sources, path, git_blob(profile.source_revision, path, env))
    for revision, directory in ((profile.red_revision, red), (profile.source_revision, good)):
        for path in PRODUCT:
            write(directory, path, git_blob(revision, f"xupertv-lib/src/{path}", env))
    results = []
    for runner, validate in ((RUNNER, validate_subtitle_payload),
                             (SELECTION_RUNNER, validate_subtitle_selection)):
        for phase, directory in (("red", red), ("green", good)):
            raw = run(node, sources / runner, directory, brs, phase, env=env)
            validate(raw, phase)
            results.append(raw.decode())
    return dict(red_revision=profile.red_revision,
                red_fail=len(RED_FAILURES) + len(RED_SELECTION_FAILURES),
                green_pass=len(PAYLOAD_LABELS) + len(SELECTION_LABELS),
                logs=results, scope="WebVTT/SRT payload and owned caption selection; physical NOT_RUN",
                recipe_inputs_sha256={name: digest(sources / name) for name in FILES},
                source_inputs_sha256={
                    phase: {name: digest(directory / name) for name in PRODUCT}
                    for phase, directory in (("red", red), ("green", good))
                })
