import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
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
assert.ok(source && brs && ["red", "red-uninstalled", "red-resume-bound", "red-renderer", "green", "trace-red", "trace-green", "legacy-red", "legacy-green", "aac-format-red", "aac-format-green", "finished-handoff"].includes(phase),
  "Usage: node run_playing_notice.mjs SOURCE BRS red|green");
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
const legacy = phase.startsWith("legacy-");
const trace = phase.startsWith("trace-") || legacy;
const aac = phase.startsWith("aac-format-");
const handoff = phase === "finished-handoff";
const profile = trace || aac || handoff ? "green" : phase;
const parts = [`function CheckFinishedHandoff() as Boolean\nreturn ${handoff}\nend function`, `function CheckAacFormatTrace() as Boolean\nreturn ${aac}\nend function`, `function CheckLegacyVideoTrace() as Boolean\nreturn ${legacy}\nend function`, `function CheckObservedTrace() as Boolean\nreturn ${trace}\nend function`, routine(player, "OnVideoState"), routine(projection, "SetPlaybackUiState"),
  ...(projection.includes("sub RefreshPlaybackForeground(") ? [routine(projection, "RefreshPlaybackForeground")] : []),
  readFileSync(new URL("PlayingNoticeFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
if (watchdog.includes("sub OnVodWatchdog(")) {
  parts.push(...["ArmVodWatchdog", "RetireVodWatchdog", "OnVodWatchdog"].map((name) => routine(watchdog, name)));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-playing-notice-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  if (trace) {
    const section = result.stdout.split("FIXTURE_OBSERVATION_START")[1].split("FIXTURE_LEGACY_START")[0];
    assert.ok(section);
    const rows = section.split(/\r?\n/).filter(line => line.startsWith("XPR_VOD_TRACE "))
      .map(line => JSON.parse(line.slice("XPR_VOD_TRACE ".length)));
    if (phase === "trace-red") {
      assert.deepEqual(rows, []);
      assert.match(section, /TRACE_PRIVATE_OBSERVED/);
    } else {
      assert.deepEqual(rows, [{stage:"video", state:"playing", codec:"hevc", audio_codec:"ac3"},
        {stage:"video", state:"buffering", codec:"unknown", audio_codec:"unknown"},
        {stage:"video", state:"playing", codec:"unknown", audio_codec:"unknown"}]);
      assert.doesNotMatch(section, /TRACE_PRIVATE/);
    }
  }
  if (aac) {
    const section = result.stdout.split("FIXTURE_AAC_FORMAT_START")[1];
    assert.ok(section);
    const rows = section.split(/\r?\n/).filter(line => line.startsWith("XPR_VOD_TRACE "))
      .map(line => JSON.parse(line.slice("XPR_VOD_TRACE ".length)));
    assert.deepEqual(rows, [
      ...Array(3).fill({stage:"video", state:"playing", codec:"avc", audio_codec:phase === "aac-format-red" ? "unknown" : "aac"}),
      {stage:"video", state:"playing", codec:"avc", audio_codec:"unknown"},
    ]);
    assert.doesNotMatch(section, /aac_not_a_roku_format/i);
  }
  if (legacy) {
    const section = result.stdout.split("FIXTURE_LEGACY_START")[1];
    assert.ok(section);
    const lines = section.split(/\r?\n/).filter(line => line.startsWith("[XuperVideo]"));
    assert.deepEqual(lines, phase === "legacy-red" ? [] : [
      "[XuperVideo] state=playing mode=live",
      "[XuperVideo] state=error mode=live errCode= -3",
      "[XuperVideo] state=error mode=live",
      "[XuperVideo] state=error mode=vod errCode= -5",
    ]);
    assert.doesNotMatch(section, /TRACE_PRIVATE/);
  }
  const expected = [
    ...Array(3).fill(profile === "red" ? "FAIL" : "PASS"),
    ...Array(3).fill("PASS"),
    ...Array(3).fill((profile === "green" || profile === "red-renderer" || profile === "red-resume-bound") ? "PASS" : "FAIL"),
    "PASS",
    (profile === "green" || profile === "red-renderer") ? "PASS" : "FAIL", "PASS",
    (profile === "green" || profile === "red-renderer") ? "PASS" : "FAIL",
    ...Array(2).fill(profile === "green" ? "PASS" : "FAIL"),
  ];
  if (handoff) expected.push("PASS", "PASS");
  const fails = expected.filter((mark) => mark === "FAIL").length;
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length - fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
