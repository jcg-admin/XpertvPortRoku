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
assert.ok(source && brs && ["red", "green", "roster-red", "roster-green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const roster = phase.startsWith("roster-");
const audio = read("components/VideoPlayer/audio/NativeAudioPreference.brs");
const parts = [
  ...(player.includes("function VodMenuSourcePending(") ? [routine(player, "VodMenuSourcePending")] : []),
  `function CheckAudioMenuRoster() as Boolean\nreturn ${roster}\nend function`,
  ...(roster ? [routine(player, "VodVariantAudioTokens"), routine(audio, "NativeAudioOrdinalMetadataMatches"),
    ...["AudioTokenPenalty", "SplitVodAudioMetadata"].map(name => routine(read("components/VideoPlayer/audio/VodAudioPreference.brs"), name))] : []),
  ...["GetAudioChoices", "GetActiveAudioTrackId"].map((name) => routine(player, name)),
  read("source/NativeAudioTracks.brs"),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  readFileSync(new URL("AudioMenuOwnerFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-audio-menu-owner-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [phase === "red" ? "FAIL" : "PASS", "PASS", phase.endsWith("-red") || phase === "red" ? "FAIL" : "PASS"];
  if (roster) expected.push(...(phase === "roster-red" ? ["PASS", "FAIL", "FAIL"] : Array(3).fill("PASS")));
  assert.deepEqual(outcomes, expected);
  const fails = outcomes.filter((mark) => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
