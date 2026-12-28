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
assert.ok(source && brs && ["red", "green", "diagnosis-red", "diagnosis-green"].includes(phase),
  "Usage: node run_vod_error_codec.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const diagnose = phase.startsWith("diagnosis-");
const parts = diagnose
  ? [routine(read("components/VideoPlayer.brs"), "IsFormatError"),
    routine(read("source/ChannelUtilities.brs"), "SafeStr"),
    readFileSync(new URL("VodFormatDiagnosisFixture.brs", import.meta.url), "utf8")]
  : [routine(read("components/HomeScreen.brs"), "ShowVodPlaybackError"),
    readFileSync(new URL("vod_error_codec_fixture.brs", import.meta.url), "utf8")];
parts.push(readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-context-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = diagnose
    ? [...Array(4).fill(phase === "diagnosis-red" ? "FAIL" : "PASS"), ...Array(6).fill("PASS")]
    : [phase === "red" ? "FAIL" : "PASS", ...Array(4).fill("PASS")];
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(outcome => outcome === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${expected.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
