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
assert.ok(source && brs && ["red", "edition-red", "green", "scope","cache-reject-red"].includes(phase),
  "Usage: node run_grid_probe_result.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/HomeScreen/HomeScreen.brs");
const parts = [routine(player, "OnCodecProbeResult"), routine(player, "OnGridCodecProbeDone"),
  ...["SyncGridCodecProbeScope", "IsVodFilterContext", "IsVodSection"].map(name => routine(player, name)),
  `function IncludeResultScopeCase() as Boolean\nreturn ${phase === "scope" || phase === "cache-reject-red"}\nend function`,
  ...(phase === "red" ? [] : [routine(player, "OnDetailCodecProbeResult")]),
  ...(phase === "red" ?
    [readFileSync(new URL("GridProbeResultFixture.brs", import.meta.url), "utf8").replace("    CheckEditionBadge(activeNode)", "")] :
    [readFileSync(new URL("GridProbeResultFixture.brs", import.meta.url), "utf8")]),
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
  const fails = ["green", "scope"].includes(phase) ? 0 : phase === "red" || phase === "cache-reject-red" ? 2 : 3;
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL", "FAIL", "PASS", "PASS"] :
    phase === "edition-red" ? [...Array(4).fill("PASS"), "FAIL", "FAIL", "PASS", "FAIL", "PASS"] :
      phase === "cache-reject-red" ? [...Array(12).fill("PASS"),"FAIL","FAIL"] : Array(phase === "scope" ? 14 : 9).fill("PASS"));
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
