import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "resume-red", "resume-green", "retry-pos-red", "retry-pos-green", "retry-deadline-red", "retry-deadline-green", "resume-title-red", "resume-title-green", "pause-red", "pause-green", "rebuffer-red", "rebuffer-green", "rebuffer-rewind-red", "rebuffer-rewind-green", "cycle-red", "cycle-green", "retained-red", "retained-green", "pending-red", "pending-green", "queued-origin-red", "queued-origin-green", "manual-start-red", "manual-start-green", "rewind-zero-red", "rewind-zero-green", "noop-rewind-red", "noop-rewind-green", "startup-route-red", "startup-route-green", "playing-route-red", "playing-route-green", "missing-position-red", "missing-position-green", "established-resume-red", "established-resume-green", "menu-projection-red", "menu-projection-green", "mature-recovery-red", "mature-recovery-green", "recovery-captions-red", "missing-rebuffer-red", "buffer-position-red", "buffer-position-green","first-advance-red","first-advance-green", "buffer-correction-red", "buffer-correction-green", "buffer-owner-red", "buffer-owner-green", "seek-before-buffer-green"].includes(phase),
  "Usage: node run_vod_watchdog.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer/VideoPlayer.brs");
const projectionPath = join(source, "components/VideoPlayer/PlaybackStatusProjection.brs");
const projection = existsSync(projectionPath) ? readFileSync(projectionPath, "utf8") : player;
const watchdogPath = join(source, "components/VideoPlayer/vod/VodPlaybackWatchdog.brs");
const watchdog = existsSync(watchdogPath) ? readFileSync(watchdogPath, "utf8") : player;
const parts = [routine(player, "PlayUrl"), routine(player, "OnVideoState"), routine(projection, "SetPlaybackUiState"),
  ...(projection.includes("sub RefreshPlaybackForeground(") ? [routine(projection, "RefreshPlaybackForeground")] : []), routine(player, "RetireVodSelection"),

  readFileSync(new URL("VodWatchdogFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
if (player.includes("RetireVodFallbackTimer()")) {
  parts.push(routine(read("components/VideoPlayer/vod/VodVariantRecovery.brs"), "RetireVodFallbackTimer"));
}
const firstAdvance = phase.startsWith("first-advance-") || phase === "mature-recovery-green";
parts.push("function CheckFirstAdvance() as Boolean\nreturn " + firstAdvance + "\nend function");
const mature = phase.startsWith("mature-recovery-");
const recoveryCaptions = phase === "buffer-position-green" || phase === "recovery-captions-red";
parts.push(`function CheckRecoveryCaptions() as Boolean\nreturn ${recoveryCaptions}\nend function`);
const correctTitleOwner = phase.startsWith("buffer-owner-") || phase === "buffer-position-green";
parts.push(`function CheckBufferClockTitleOwner() as Boolean\nreturn ${correctTitleOwner}\nend function`);
const correctedClock = phase.startsWith("buffer-correction-") || phase === "buffer-position-green";
parts.push(`function CheckBufferClockCorrection() as Boolean\nreturn ${correctedClock}\nend function`);
const bufferedPosition = phase.startsWith("buffer-position-") || phase === "missing-rebuffer-red" || phase === "recovery-captions-red";
const missingRebuffer = phase === "buffer-position-green" || phase === "missing-rebuffer-red" || phase === "recovery-captions-red";
parts.push(`function CheckMissingRebufferClock() as Boolean\nreturn ${missingRebuffer}\nend function`);
parts.push(`function CheckBufferedPosition() as Boolean\nreturn ${bufferedPosition}\nend function`);
parts.push(`function CheckMatureRecovery() as Boolean
return ${mature}
end function`);
parts.push(routine(player, "GetVodRetrySnapshot"), routine(player, "StreamFormatForUrl"));
const retryDeadline = phase.startsWith("retry-deadline-");
parts.push(`function CheckOwnedRetryDeadline() as Boolean\nreturn ${retryDeadline}\nend function`);
const retryPos = phase.startsWith("retry-pos-");
parts.push(`function CheckPendingRetryPosition() as Boolean\nreturn ${retryPos}\nend function`);
parts.push(routine(player, "ApplyVodRetrySeek"), routine(player, "BindVodRetrySeek"));
const resume = phase.startsWith("resume-");
const title = phase.startsWith("resume-title-");
parts.push(`function CheckPositionTitleOwner() as Boolean\nreturn ${title}\nend function`);
parts.push(`function CheckStartupResume() as Boolean\nreturn ${resume}\nend function`);
const rebufferRewind = phase.startsWith("rebuffer-rewind-");
parts.push(`function CheckRebufferRewind() as Boolean\nreturn ${rebufferRewind}\nend function`);
const rebuffer = phase.startsWith("rebuffer-");
parts.push(`function CheckRebuffer() as Boolean\nreturn ${rebuffer}\nend function`);
const cycle = phase.startsWith("cycle-");
parts.push(`function CheckAlternateCycle() as Boolean\nreturn ${cycle}\nend function`);
const manual = phase.startsWith("manual-start-");
parts.push(`function CheckManualStartupSeek() as Boolean\nreturn ${manual}\nend function`);
const playingRoute = phase.startsWith("playing-route-");
parts.push(`function CheckPlayingWithoutMovement() as Boolean\nreturn ${playingRoute}\nend function`);
const established = phase.startsWith("established-resume-");
parts.push(`function CheckEstablishedResume() as Boolean\nreturn ${established}\nend function`);
const menuProjection = phase.startsWith("menu-projection-");
parts.push(`function CheckMenuProjection() as Boolean\nreturn ${menuProjection}\nend function`);
const missing = phase.startsWith("missing-position-");
parts.push(`function CheckMissingPosition() as Boolean\nreturn ${missing}\nend function`);
const route = phase.startsWith("startup-route-");
parts.push(`function CheckStartRouteRecovery() as Boolean\nreturn ${route}\nend function`);
const rewind = phase.startsWith("rewind-zero-");
parts.push(`function CheckRewindNearStart() as Boolean\nreturn ${rewind}\nend function`);
const noopRewind = phase.startsWith("noop-rewind-");
parts.push(`function CheckNoopRewind() as Boolean\nreturn ${noopRewind}\nend function`);
const seekBeforeBuffer = phase === "seek-before-buffer-green";
parts.push(`function CheckSeekBeforeBuffer() as Boolean\nreturn ${seekBeforeBuffer}\nend function`);
if (seekBeforeBuffer || rebuffer || cycle || manual || rewind || noopRewind) parts.push(routine(read("components/VideoPlayer/PlaybackTransportControls.brs"), "SeekBy"));
const retained = phase.startsWith("retained-");
parts.push(`function CheckRetainedPosition() as Boolean\nreturn ${retained}\nend function`);
const queuedOrigin = phase.startsWith("queued-origin-");
parts.push(`function CheckQueuedResumeOrigin() as Boolean\nreturn ${queuedOrigin}\nend function`);
const pending = phase.startsWith("pending-");
parts.push(`function CheckPendingSeekBeforePlaying() as Boolean\nreturn ${pending}\nend function`);
parts.push(routine(player, "OnPosition"), "sub RenderSubAt(position as Dynamic)\nend sub");
const pause = phase.startsWith("pause-");
parts.push(`function CheckPausedStartup() as Boolean\nreturn ${pause}\nend function`);
const enabled = watchdog.includes("sub OnVodWatchdog(");
if (enabled) {
  parts.push(...["ArmVodWatchdog", "RetireVodWatchdog", "OnVodWatchdog"].map(name => routine(watchdog, name)));
}
parts.push("function HasVodWatchdog() as Boolean\nreturn " + enabled + "\nend function");
parts.push("sub ObserveVodWatchProgress(progress as Object, now as Integer)\nend sub");
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-fallback-capability-"));
try {
  mkdirSync(join(dir, "components"));
  const program = join(dir, "components", "probe.brs");
  writeFileSync(join(dir, "manifest"), "title=Timer controls\nmajor_version=1\n");
  writeFileSync(join(dir, "components", "WatchFixture.xml"), '<component name="WatchFixture" extends="Group"><script type="text/brightscript" uri="pkg:/components/probe.brs" /></component>');
  const host = join(dir, "host.brs");
  writeFileSync(host, 'sub Main()\nCreateObject("roSGNode", "WatchFixture")\nend sub\n');
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, host], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? ["FAIL","FAIL","FAIL","FAIL","PASS","PASS","PASS","PASS","PASS","PASS"] : Array(10).fill("PASS");
  if (resume) expected.push(...(phase === "resume-red" ? Array(5).fill("FAIL") : Array(5).fill("PASS")));
  if (title) expected.push(phase.endsWith("-red") ? "FAIL" : "PASS", "PASS");
  if (retryPos) expected.push(phase.endsWith("-red") ? "FAIL" : "PASS", "PASS", "PASS");
  if (retryDeadline) expected.push(...Array(2).fill(phase.endsWith("-red") ? "FAIL" : "PASS"), "PASS");
  if (pause) expected.push(...(phase === "pause-red" ? ["PASS", "FAIL", "FAIL", "FAIL", "PASS"] : Array(5).fill("PASS")));
  if (rebuffer) expected.push(...(phase === "rebuffer-red" ? ["FAIL", "FAIL", "PASS", "FAIL", "PASS", "PASS"] : Array(6).fill("PASS")));
  if (rebufferRewind) expected.push(phase.endsWith("-red") ? "FAIL" : "PASS", "PASS");
  if (cycle) expected.push(...(phase === "cycle-red" ? ["PASS", "PASS", "PASS", "FAIL", "PASS", "FAIL"] : Array(6).fill("PASS")));
  if (retained) expected.push(...(phase === "retained-red" ? ["FAIL", "FAIL", "FAIL", "PASS"] : Array(4).fill("PASS")));
  if (queuedOrigin) expected.push("PASS", phase.endsWith("-red") ? "FAIL" : "PASS", "PASS");
  if (pending) expected.push(...(phase === "pending-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS")));
  if (manual) expected.push(...(phase === "manual-start-red" ? ["FAIL", "PASS", "FAIL", "FAIL", "PASS"] : Array(5).fill("PASS")));
  if (noopRewind) expected.push(...Array(2).fill(phase.endsWith("-red") ? "FAIL" : "PASS"));
  if (rewind) expected.push(...(phase === "rewind-zero-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS")));
  if (route) expected.push(...Array(4).fill(phase === "startup-route-red" ? "FAIL" : "PASS"));
  if (playingRoute) expected.push(...Array(8).fill(phase === "playing-route-red" ? "FAIL" : "PASS"));
  if (missing) expected.push(...Array(4).fill(phase === "missing-position-red" ? "FAIL" : "PASS"));
  if (established) expected.push("PASS", phase === "established-resume-red" ? "FAIL" : "PASS");
  if (bufferedPosition) expected.push(...(phase === "buffer-position-red" ? ["FAIL","FAIL","FAIL","FAIL","PASS","PASS","PASS","FAIL","PASS"] : Array(9).fill("PASS")));
  if (missingRebuffer) expected.push(...(phase === "missing-rebuffer-red" ? ["PASS","PASS","PASS","FAIL","FAIL"] : Array(5).fill("PASS")));
  if (correctedClock) for (let i=0;i<2;i++) expected.push("PASS","PASS",phase === "buffer-correction-red" ? "FAIL" : "PASS","PASS","PASS");
  if (correctTitleOwner) for (let i=0;i<2;i++) expected.push(...Array(3).fill(phase === "buffer-owner-red" ? "FAIL" : "PASS"),"PASS","PASS");
  if (recoveryCaptions) expected.push("PASS",phase === "recovery-captions-red" ? "FAIL" : "PASS","PASS","PASS","PASS");
  if (mature) expected.push(...(phase.endsWith("-red") ? ["FAIL","FAIL","FAIL","PASS","PASS","PASS","PASS"] : Array(7).fill("PASS")));
  if (menuProjection) expected.push(phase === "menu-projection-red" ? "FAIL" : "PASS");
  if (seekBeforeBuffer) expected.push(...Array(13).fill("PASS"));
  if (firstAdvance) expected.push(...(phase.endsWith("-red") ? ["FAIL","FAIL","PASS","PASS","PASS","FAIL","PASS"] : Array(7).fill("PASS")));
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(mark => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
