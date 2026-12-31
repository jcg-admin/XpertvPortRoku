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
assert.ok(source && brs && ["red", "green", "done-red", "done-green", "history-red"].includes(phase),
  "Usage: node run_grid_codec_timer.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/HomeScreen/HomeScreen.brs");
const checkDone = phase.startsWith("done-") || phase === "history-red";
const checkHistory = phase === "done-green" || phase === "history-red";
const parts = [routine(player, "OnGridCodecProbeTimer"),
  ...(checkDone ? [routine(player, "OnGridCodecProbeDone")] : []),
  ...["SyncGridCodecProbeScope", "GridCodecProbeEligible"].filter(name => player.includes("function " + name + "(") || player.includes("sub " + name + "(")).map(name => routine(player, name)),
  `function CheckCompletion() as Boolean\nreturn ${checkDone}\nend function`,
  `function CheckHistory() as Boolean\nreturn ${checkHistory}\nend function`,
  readFileSync(new URL("grid_codec_timer_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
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
  const fails = phase === "red" ? 3 : phase === "done-red" ? 2 : phase === "history-red" ? 4 : 0;
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL","FAIL","PASS","FAIL"] : [...Array(4).fill("PASS"), ...(checkDone ? [phase === "done-red" ? "FAIL" : "PASS", phase === "done-red" ? "FAIL" : "PASS", "PASS", "PASS"] : []), ...(checkHistory ? Array(4).fill(phase === "history-red" ? "FAIL" : "PASS") : [])]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
