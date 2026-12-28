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
assert.ok(source && brs && ["red", "green", "deadline-red", "deadline-green"].includes(phase), "Usage: node run_ts_audio_playback.mjs SOURCE BRS");
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/audio/TsAudioPlayback.brs");
const watchdog = read("components/VideoPlayer/vod/VodPlaybackWatchdog.brs");
const parts = [
  ...["ArmVodWatchdog", "RetireVodWatchdog", "OnVodWatchdog"].map((name) =>
    routine(watchdog, name).replace('CreateObject("roSGNode", "Timer")', "MakeTsWatchTimer()")),
  `function IncludeTsSetupDeadline() as Boolean\nreturn ${phase.startsWith("deadline")}\nend function`,
  routine(player, "StartTsAudioProxy").replace('CreateObject("roSGNode", "TsAudioProxy")', "MakeTsProxyFixture()"),
  ...(player.includes("sub FallBackFromTsProxy(") ? [routine(player, "FallBackFromTsProxy")] : []),
  ...["StopTsProxy", "OnTsProxyReady", "OnTsProxyError", "OnTsProxyTracks"]
    .map((name) => routine(player, name)),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  readFileSync(new URL("TsAudioPlaybackFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-ts-audio-playback-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? [...Array(8).fill("PASS"),"FAIL","FAIL","FAIL","PASS","FAIL","FAIL"] : Array(14).fill("PASS");
  if (phase === "deadline-red") expected.push("FAIL","FAIL","FAIL","FAIL","PASS");
  if (phase === "deadline-green") expected.push(...Array(5).fill("PASS"));
  assert.deepEqual(outcomes, expected);
  const failures = outcomes.filter((state) => state === "FAIL").length;
  assert.equal(result.stdout.trim().split(/\r?\n/).at(-1), "FAILURES= " + failures);
  console.log(`SUMMARY ${outcomes.length - failures} PASS ${failures} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
