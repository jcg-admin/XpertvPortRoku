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

const [source, brs] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_ts_audio_playback.mjs SOURCE BRS");
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/TsAudioPlayback.brs");
const parts = [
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
  assert.deepEqual(outcomes, Array(8).fill("PASS"));
  assert.match(result.stdout, /FAILURES= 0\s*$/);
  console.log("SUMMARY 8 PASS 0 FAIL");
} finally {
  rmSync(dir, {recursive: true, force: true});
}
