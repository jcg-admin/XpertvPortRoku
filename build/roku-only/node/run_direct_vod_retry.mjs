import {videoBridgeFactory} from "./roku_harness_source.mjs";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_direct_vod_retry.mjs SOURCE BRS");
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const launch = routine(player, "PlayUrl");
const playWrite = 'm.video.control = "play"';
assert.equal(launch.split(playWrite).length, 2);
const renewal = routine(player, "RenewTerminalVodRenderer");
const factory = 'CreateObject("roSGNode", "Video")';
assert.equal(renewal.split(factory).length, 2);
const setup = readFileSync(new URL("TerminalVideoRenewalFixture.brs", import.meta.url), "utf8").split("sub Main()");
assert.equal(setup.length, 2);
const probeSource = read("components/VideoPlayer/vod/VodSourceProbe.brs");
const liveDash = phase.startsWith("live-dash-");
const denial = phase.startsWith("denial-");
const cross = phase.startsWith("cross-");
const deadline = phase.startsWith("deadline-");
const initial = phase.startsWith("initial-deadline-");
const initialStart = phase.startsWith("initial-start-");
const initialReady = probeSource.includes("sub FinishInitialVodProbeDeadline(");
const watchdogReady = probeSource.includes("sub OnVodAlternateProbeDeadline(");
if (phase === "deadline-green" && watchdogReady) {
  assert.match(routine(probeSource, "OnVodAlternateProbeDeadline"), /if remaining > 0\s+deadline\.timer\.control = "stop"\s+deadline\.timer\.duration = remaining \/ 1000\.0\s+deadline\.timer\.control = "start"/);
}
const opaqueCase = phase.startsWith("opaque-") || cross || deadline;
const withVariantRecovery = probeSource.includes('\n    if TryNextVodVariant("hosts_agotados") then return');
const crossReady = cross && withVariantRecovery;
const recovery = cross || withVariantRecovery ? read("components/VideoPlayer/vod/VodVariantRecovery.brs") : "";
const withAlternateProbe = probeSource.includes("sub ProbeVodAlternateRoute(");
const parts = [
  `function CheckLiveDashRecovery() as Boolean\nreturn ${liveDash}\nend function`,
  ...(liveDash ? [routine(read("components/VideoPlayer/hls/LiveManifestTransport.brs"), "RetireProxyForVod")] : []),
  `function CheckProbeDenial() as Boolean\nreturn ${denial}\nend function`,
  ...(probeSource.includes("sub FailVodProbeAccess(") ? [routine(probeSource, "FailVodProbeAccess")] : []),
  `function CheckFallbackFormatOwner() as Boolean\nreturn ${phase.startsWith("fallback-format-")}\nend function`,
  `function CheckProbeFormatReason() as Boolean\nreturn ${phase.startsWith("probe-format-")}\nend function`,
  `function CheckExhaustedFormat() as Boolean\nreturn ${phase.startsWith("exhausted-format-")}\nend function`,
  `function CheckInitialProbeStart() as Boolean\nreturn ${initialStart}\nend function`,
  `function CheckInitialProbeDeadline() as Boolean\nreturn ${initial}\nend function`,
  `function HasInitialProbeDeadline() as Boolean\nreturn ${initialReady}\nend function`,
  ...(initialReady ? [routine(probeSource, "FinishInitialVodProbeDeadline")] : []),
  `function CheckAlternateProbeDeadline() as Boolean\nreturn ${deadline}\nend function`,
  `function HasAlternateProbeDeadline() as Boolean\nreturn ${watchdogReady}\nend function`,
  ...(watchdogReady ? [routine(probeSource, "OnVodAlternateProbeDeadline"),
    routine(probeSource, "RetireVodAlternateProbeDeadline"),
    routine(probeSource, "ArmVodAlternateProbeDeadline").replace('CreateObject("roSGNode", "Timer")', "FixtureAlternateDeadline()")] : []),
  `function CheckCrossVariantProbe() as Boolean\nreturn ${cross}\nend function`,
  `function HasCrossVariantProbe() as Boolean\nreturn ${crossReady}\nend function`,
  ...(cross || withVariantRecovery ? [routine(recovery, "TryNextVodVariant").replace('CreateObject("roSGNode", "Timer")', "FixtureFallbackTimer()"),
    routine(recovery, "OnVodFallbackTimer"), routine(recovery, "RetireVodFallbackTimer"),
    routine(player, "RetireVodSelection"), routine(player, "ClearPlaybackError"),
    routine(read("source/HardwareCapabilities.brs"), "Hardware_CodecSupported"),
    routine(read("source/HardwareCapabilities.brs"), "Hardware_VariantSupported"),
    routine(read("components/VideoPlayer/vod/VodFallbackSelection.brs"), "FindNextDirectVodVariant"),
    routine(readFileSync(videoBridgeFactory({source}).path, "utf8"), "ReadVideoBridgeHost"),
    routine(probeSource, "PlayVodUrl").replace('createObject("roSGNode", "VodProbeTask")', "FixtureAlternateProbe()").replace('CreateObject("roTimespan")', "FixtureInitialClock()")] : []),
  `function HasOpaqueAlternateProbe() as Boolean\nreturn ${withAlternateProbe}\nend function`,
  `function CheckOpaqueAlternateProbe() as Boolean\nreturn ${opaqueCase}\nend function`,
  ...(withAlternateProbe ? [routine(probeSource, "ProbeVodAlternateRoute").replace('CreateObject("roTimespan")', "FixtureAlternateClock()")
    .replace('CreateObject("roSGNode", "VodProbeTask")', "FixtureAlternateProbe()"),
    routine(probeSource, "OnVodHostPicked")] : []),
  launch.replace(playWrite, "RecordPlayWrite()\n    " + playWrite),
  renewal.replace(factory, "CreateFixtureRenderer()"),
  ...["OnVideoState", "IsFormatError", "ObserveVideoRenderer", "LaunchVodStream", "StreamFormatForUrl"].map((name) => routine(player, name)),
  routine(read("components/VideoPlayer/vod/VodSourceProbe.brs"), "PlayVodUrlAt"),
  routine(read("components/VideoPlayer/audio/TsAudioPlayback.brs"), "StopTsProxy"),
  read("components/VideoPlayer/vod/VodRouteContext.brs"),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  setup[0],
  readFileSync(new URL("DirectVodRetryFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-direct-vod-retry-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const entry = resolve(brs);
  const args = ["-r", dir, program];
  const scriptEntry = /\.m?js$/i.test(entry);
  const result = spawnSync(scriptEntry ? process.execPath : entry,
    scriptEntry ? [entry, ...args] : args, {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = Array(10).fill("PASS");
  if (opaqueCase) expected.push(phase === "opaque-red" ? "FAIL" : "PASS");
  if (opaqueCase && withAlternateProbe) expected.push(...Array(9).fill("PASS"));
  if (cross) expected.push(phase === "cross-red" ? "FAIL" : "PASS");
  if (crossReady) expected.push(...Array(3).fill("PASS"));
  if (deadline) expected.push(phase === "deadline-red" ? "FAIL" : "PASS");
  if (deadline && watchdogReady) expected.push(...Array(14).fill("PASS"));
  if (initial) expected.push(phase === "initial-deadline-red" ? "FAIL" : "PASS");
  if (initial && initialReady) expected.push(...Array(6).fill("PASS"));
  if (initialStart) expected.push(...(phase === "initial-start-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS")));
  if (phase.startsWith("exhausted-format-")) expected.push(phase.endsWith("-red") ? "FAIL" : "PASS");
  if (phase.startsWith("probe-format-")) expected.push(phase.endsWith("-red") ? "FAIL" : "PASS", "PASS");
  if (phase.startsWith("fallback-format-")) expected.push("PASS", phase.endsWith("-red") ? "FAIL" : "PASS");
  if (denial) expected.push(...Array(4).fill(phase === "denial-red" ? "FAIL" : "PASS"));
  if (liveDash) expected.push(phase === "live-dash-red" ? "FAIL" : "PASS", "PASS", "PASS");
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(mark => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp("FAILURES= " + fails + "\\s*$"));
  console.log(`SUMMARY ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
