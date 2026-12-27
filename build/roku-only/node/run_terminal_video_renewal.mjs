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
assert.ok(source && brs && ["red", "green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer.brs");
const parts = [routine(player, "PlayUrl")];
if (phase === "green") {
  parts.push(routine(player, "ObserveVideoRenderer"), routine(player, "RenewTerminalVodRenderer")
    .replace('CreateObject("roSGNode", "Video")', 'CreateFixtureRenderer()'));
}
parts.push(routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  readFileSync(new URL("TerminalVideoRenewalFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
);
const dir = mkdtempSync(join(tmpdir(), "xpr-vod-progress-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "red" ? 3 : 0;
  assert.deepEqual(outcomes, [...Array(3).fill(fails ? "FAIL" : "PASS"), ...Array(3).fill("PASS")]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${6-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
