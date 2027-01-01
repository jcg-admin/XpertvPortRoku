import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, name) {
  const code = data.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "mi"))?.[0];
  assert.ok(code, name);
  return code;
}
const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "characterize", "same-retry", "episode-transition", "progress-red", "progress", "bounded-red", "bounded", "manual-red", "manual", "probe-stop", "caption-red", "caption", "track-owner-red", "track-owner-green", "caption-owner-red", "caption-owner-green", "pending-menu-red", "pending-menu-green", "quality-compat-red", "quality-compat-green", "quality-summary-red", "quality-summary-green", "quality-owner-red", "quality-owner-green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const here = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const parts = ["OnVodSlbResp", "OnVodLicResp", "DetachVodPortalTask", "FailVodPortalSelection",
  "TryStartVod", "VodVariantScore", "GetQualityChoices", "VodQualityOptionLabel", "VodQualityShort",
  "ApplyAudioChoice", "SwitchVodVariantByIndex", "CurPos"].map((name) => routine(player, name));
const preference = read("components/VideoPlayer/audio/NativeAudioPreference.brs");
if (player.includes("RememberNativeAudioRequest(requested)")) {
  parts.push(...["RememberNativeAudioRequest", "NativeAudioLanguageIdentity",
    "ConfirmNativeAudioPreference", "OwnsNativeAudioPreference"].map(name => routine(preference, name)));
}
parts.push(read("source/NativeAudioTracks.brs"));

let oldFixture = here("../../../.agents/workspace/product-characterization/runs/coord-hevc-route-gate/doubles.brs")
  .split("sub Main()")[0];
const taskFixture = here("VodPortalHandoffFixture.brs").split("sub Main()")[0];
const qualityOwner = phase.startsWith("quality-owner-");
parts.push(`function CheckVariantSwitchOwnership() as Boolean\nreturn ${qualityOwner}\nend function`);
const qualitySummary = phase.startsWith("quality-summary-");
const variantCompatibility = phase.startsWith("quality-compat-") || qualitySummary;
parts.push(`function CheckVariantCompatibility() as Boolean\nreturn ${variantCompatibility}\nend function`);
parts.push(`function CheckQualitySummary() as Boolean\nreturn ${qualitySummary}\nend function`);
const hardware = read("source/HardwareCapabilities.brs");
if (hardware.includes("function Hardware_VariantSupported(")) {
  parts.push(routine(hardware, "Hardware_VariantSupported"));
  oldFixture = oldFixture.replace(routine(oldFixture, "Hardware_CodecSupported"), routine(hardware, "Hardware_CodecSupported"));
}
const pendingMenu = phase.startsWith("pending-menu-");
if (player.includes("function VodMenuSourcePending(")) parts.push(routine(player, "VodMenuSourcePending"));
parts.push(`function CheckPendingVodMenu() as Boolean\nreturn ${pendingMenu}\nend function`);
if (qualityOwner) parts.push(routine(player, "ApplySubItemChoice"));
if (pendingMenu || qualitySummary) {
  const rows = read("components/VideoPlayer/PlaybackMenuRows.brs");
  parts.push(...["ActiveLabelOf", "BuildPlayerMenuRows"].map(name => routine(rows, name)),
    ...["GetAudioChoices", "GetActiveAudioTrackId", "ApplySubItemChoice", "SubSizeConfigs"].map(name => routine(player, name)),
    routine(read("source/ScreenModePreference.brs"), "ScreenFormats"),
    routine(read("source/VisualTheme.brs"), "Tern"));
}
const captions = read("components/VideoPlayer/subtitles/CaptionTrackSelection.brs");
parts.push(routine(captions, "GetSubChoices"), routine(captions, "ApplySubChoice"));
for (const name of ["CaptionFieldText", "CaptionTrackId", "CaptionIdentityCounts", "CaptionRendererRetired",
  "NativeCaptionLanguageIdentity", "RememberNativeCaptionRequest", "OwnsNativeCaptionPreference", "ConfirmNativeCaptionPreference"]) {
  if (captions.includes("function " + name + "(") || captions.includes("sub " + name + "(")) parts.push(routine(captions, name));
}
const recovery = phase === "characterize";
const sameRetry = phase === "same-retry";
const manual = ["manual-red", "manual"].includes(phase);
const bounded = ["bounded-red", "bounded", "manual-red", "manual"].includes(phase);
const probeStop = phase === "probe-stop";
const progress = probeStop || ["episode-transition", "progress-red", "progress", "bounded-red", "bounded", "manual-red", "manual"].includes(phase);
if (recovery || sameRetry || progress) {
  oldFixture = oldFixture.replace(routine(oldFixture, "VodCollectCdns"), routine(player, "VodCollectCdns"));
  parts.push(...["OnVodContentSet", "GetCachedSlb", "HostOf"].map((name) => routine(player, name)));
  parts.push("function CurrentWatchScope() as Dynamic\nreturn invalid\nend function");
  parts.push(routine(read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "ResetSubContent"));
  if (read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs").includes("function CreateSubtitleCache(")) parts.push(routine(read("components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "CreateSubtitleCache"));
  parts.push(routine(read("source/ChannelUtilities.brs"), "IsValidStr"));
}
if (!recovery && !sameRetry && !progress) parts.push("sub CharacterizeNewVodTitle()\nend sub");
if (sameRetry || progress) parts.push(routine(player, "OnControlChanged"));
else parts.push("sub CharacterizeSameVodTitle()\nend sub");
parts.push(`function CheckVodTitleRecovery() as Boolean\nreturn ${recovery}\nend function`);
parts.push(`function CheckSameVodRetry() as Boolean\nreturn ${sameRetry}\nend function`);
if (progress) {
  const home = read("components/HomeScreen/HomeScreen.brs");
  parts.push(...["StartVodPlayback", "OnPlayerState", "ShowVodPlaybackError", "HandleVodErrorKey", "IsLiveSection"]
    .map((name) => routine(home, name)));
  parts.push(...["BuildVodEpisodeNavigation","HasPlayableEpisodeId","IsAvailableVodSeasonRow","IsLocked","IsCatAdult"].map(name=>routine(home,name)));
  parts.push(restrictionShape(read("source/ProtocolAndParentalControls.brs"),home),read("source/VodSeasonPresentation.brs"));
  parts.push(...catalogRowContextSupport(source,parts));
  if (probeStop) {
    oldFixture = oldFixture.replace(routine(oldFixture, "SetVodPlaybackState"), routine(player, "SetVodPlaybackState"));
    oldFixture = oldFixture.replace(routine(oldFixture, "StreamFormatForUrl"), routine(player, "StreamFormatForUrl"));
    parts.push(routine(read("components/VideoPlayer/vod/VodSourceProbe.brs"), "OnVodHostPicked"));
  } else parts.push("sub OnVodHostPicked(event as Object)\nend sub");
  parts.push(...["OnPosition", "OnVideoState"].map((name) => routine(player, name)));
  parts.push(routine(read("source/VisualTheme.brs"), "Tern"));
  if (home.includes("AppendVodDiagnostic(")) {
    parts.push(routine(read("source/DebugStatusPresentation.brs"), "AppendVodDiagnostic"));
  }
  if (phase !== "progress-red") {
    assert.match(read("components/VideoPlayer/VideoPlayer.xml"), /<field id="vodRetryRequest"[^>]*type="assocarray"/);
    assert.match(read("components/VideoPlayer/VideoPlayer.xml"), /<function name="GetVodRetrySnapshot"/);
    parts.push(routine(player, "GetVodRetrySnapshot"));
  } else {
    parts.push("function GetVodRetrySnapshot() as Dynamic\nreturn invalid\nend function");
  }
  for (const name of ["BindVodRetrySeek", "ApplyVodRetrySeek"]) {
    if (player.includes(`sub ${name}(`)) parts.push(routine(player, name));
    else if (name === "BindVodRetrySeek") parts.push("sub BindVodRetrySeek(isLive as Boolean)\nend sub");
  }
} else parts.push("sub CharacterizeProgressRetry()\nend sub");
parts.push(`function CheckEpisodeTransition() as Boolean\nreturn ${phase === "episode-transition"}\nend function`);
parts.push(`function CheckVodProgressRetry() as Boolean\nreturn ${progress}\nend function`);
parts.push(`function CheckBoundedVodRetry() as Boolean\nreturn ${bounded}\nend function`);
if (!bounded) parts.push("sub CharacterizeBoundedRetry()\nend sub");
if (manual) parts.push(routine(read("components/VideoPlayer/PlaybackTransportControls.brs"), "SeekBy"));
else parts.push("sub CharacterizeManualRetry()\nend sub");
parts.push(`function CheckManualVodRetry() as Boolean\nreturn ${manual}\nend function`);
const caption = ["caption-red", "caption"].includes(phase);
const trackOwner = phase.startsWith("track-owner-");
const captionOwner = phase.startsWith("caption-owner-");
parts.push(`function CheckCaptionSourceOwner() as Boolean\nreturn ${captionOwner}\nend function`);
parts.push(`function CheckManualTrackOwnership() as Boolean\nreturn ${trackOwner}\nend function`);
parts.push(`function CheckPendingBridgeCaptions() as Boolean\nreturn ${caption}\nend function`);
parts.push(`function CheckVodProbeStop() as Boolean\nreturn ${probeStop}\nend function`);
parts.push("sub ObserveVodWatchProgress(progress as Object, now as Integer)\nend sub");
if (player.includes("VodQualityPreference()")) parts.push(readFileSync(join(source, "source/VodQualityPreference.brs"), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-menu-readiness-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [...parts, oldFixture, taskFixture, here("VodMenuReadinessFixture.brs"),
    ...((recovery || sameRetry || progress) ? [here("VodMenuTitleRecoveryFixture.brs")] : []),
    ...((sameRetry || progress) ? [here("VodSameTitleRetryFixture.brs")] : []),
    ...(progress ? [here("VodProgressRetryFixture.brs")] : []),
    ...(bounded ? [here("VodBoundedRetryFixture.brs")] : []),
    ...(manual ? [here("VodRetryManualSeekFixture.brs")] : []),
    here("../../../tests/roku/check_value.brs")].join("\n"));addLivePreviewOwnerFixture(entry);
  const run = spawnSync(resolve(brs), ["-r", dir, entry], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(rows, [
    ...Array(2).fill(phase === "red" ? "FAIL" : "PASS"), "PASS",
    ...Array(4).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS",
    ...(recovery ? Array(6).fill("PASS") : []),
    ...(sameRetry ? Array(10).fill("PASS") : []),
    ...(progress ? [...Array(3).fill(phase === "progress-red" ? "FAIL" : "PASS"), ...Array(9).fill("PASS")] : []),
    ...(phase === "episode-transition" ? Array(4).fill("PASS") : []),
    ...(probeStop ? Array(3).fill("PASS") : []),
    ...(bounded ? [...Array(2).fill(phase === "bounded-red" ? "FAIL" : "PASS"), ...Array(6).fill("PASS"),
      ...Array(2).fill(phase === "bounded-red" ? "FAIL" : "PASS")] : []),
    ...(manual ? ["PASS", phase === "manual-red" ? "FAIL" : "PASS", "PASS"] : []),
    ...(trackOwner ? (phase === "track-owner-red" ? ["FAIL", "FAIL", "FAIL", "PASS", "PASS"] : Array(5).fill("PASS")) : []),
    ...(qualityOwner ? (phase === "quality-owner-red" ? ["PASS","FAIL","FAIL","PASS"] : Array(4).fill("PASS")) : []),
    ...(variantCompatibility ? (phase === "quality-compat-red" ? ["FAIL","PASS","FAIL","FAIL","FAIL"] : Array(5).fill("PASS")) : []),
    ...(pendingMenu ? (phase === "pending-menu-red" ? ["FAIL","FAIL","FAIL","FAIL","PASS","PASS"] : Array(6).fill("PASS")) : []),
    ...(qualitySummary ? [phase === "quality-summary-red" ? "FAIL" : "PASS"] : []),
    ...(captionOwner ? (phase === "caption-owner-red" ? ["FAIL", "FAIL", "FAIL", "PASS", "PASS"] : Array(5).fill("PASS")) : []),
    ...(caption ? [...Array(2).fill(phase === "caption-red" ? "FAIL" : "PASS"), "PASS"] : []),
  ]);
  assert.match(run.stdout, phase === "red" ? /FAILURES= 6\s*$/ : phase === "progress-red" ? /FAILURES= 3\s*$/ : phase === "bounded-red" ? /FAILURES= 4\s*$/ : phase === "manual-red" ? /FAILURES= 1\s*$/ : phase === "track-owner-red" ? /FAILURES= 3\s*$/ : phase === "quality-compat-red" ? /FAILURES= 4\s*$/ : phase === "pending-menu-red" ? /FAILURES= 4\s*$/ : phase === "quality-owner-red" ? /FAILURES= 2\s*$/ : phase === "quality-summary-red" ? /FAILURES= 1\s*$/ : phase === "caption-owner-red" ? /FAILURES= 3\s*$/ : phase === "caption-red" ? /FAILURES= 2\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
