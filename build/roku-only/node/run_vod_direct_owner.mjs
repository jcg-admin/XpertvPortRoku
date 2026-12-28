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
assert.ok(source && brs && ["red", "red-duration", "green", "owner-red", "owner-green"].includes(phase),
  "Usage: node run_vod_direct_owner.mjs SOURCE BRS red|red-duration|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/VideoPlayer.brs");
const ownerCase = phase.startsWith("owner-");
const parts = [routine(player, "OnVodUrlSet"), routine(player, "StreamFormatForUrl"),
  `function CheckDirectSourceOwnership() as Boolean\nreturn ${ownerCase}\nend function`,
  `function ExpectedDirectSuccessorGeneration() as Integer\nreturn ${phase === "owner-red" ? 4 : 2}\nend function`,
  readFileSync(new URL("VodDirectOwnerFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
const dir = mkdtempSync(join(tmpdir(), "xpr-direct-format-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? ["FAIL", "FAIL", "PASS", "PASS", "FAIL"]
    : phase === "red-duration" ? ["PASS", "PASS", "PASS", "PASS", "FAIL"] : Array(5).fill("PASS");
  if (ownerCase) expected.push(...Array(3).fill(phase === "owner-red" ? "FAIL" : "PASS"), "PASS");
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter(outcome => outcome === "FAIL").length;
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
