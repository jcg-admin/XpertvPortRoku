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
assert.ok(source && brs && ["red", "catalog-owner-red", "green"].includes(phase),
  "Usage: node run_grid_probe_done.mjs SOURCE BRS red|green");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const player = read("components/HomeScreen/HomeScreen.brs");
const fixture = readFileSync(new URL("GridProbeDoneFixture.brs", import.meta.url), "utf8");
const parts = [routine(player, "OnGridCodecProbeDone"),
  ...(phase === "red" ? ["function IsVodFilterContext() as Boolean\nreturn true\nend function"]
    : ["ApplyVodFilter", "SetGridError", "EnsureRowVisible", "MaybeLoadMoreVod",
      "IsVodSection", "IsVodFilterContext"].map(name => routine(player, name))),
  phase === "red" ? fixture.replace("    CheckCatalogStateAfterCodecDone(current)", "") : fixture,
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
if (player.includes("function IsHomeShelf(")) parts.push(routine(player,"IsHomeShelf"));
if (player.includes("SyncGridCodecProbeScope()")) {
  if (player.includes("function VodCodecScopePrefix(")) parts.push(routine(player,"VodCodecScopePrefix"), routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope"), "function CurrentWatchScope() as Dynamic\nreturn \"v1:\" + String(64,\"a\")\nend function", readFileSync(new URL("codec_scope_fixture.brs",import.meta.url),"utf8"));
  parts.push(...["SyncGridCodecProbeScope", "GridCodecProbeEligible", "VodCodecKey", "VodContentVersion"]
    .map(name => routine(player, name)));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-seek-context-"));
try {
  const program = join(dir, "probe.brs");
  if (phase !== "red" && player.includes("ResolveCatalogSelection(")) parts.push(readFileSync(join(source, "source/CatalogSelection.brs"), "utf8"));
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const fails = phase === "green" ? 0 : 2;
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL","PASS","PASS","FAIL"] :
    phase === "catalog-owner-red" ? [...Array(4).fill("PASS"), "FAIL", "PASS", "FAIL", "PASS"] : Array(8).fill("PASS"));
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
