import {liveCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green","ttl-red"].includes(phase));
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const parts = ["LoadItemsForCurrentCategory", "RetireCatalogItemTask", "OnItemsError"].map((name) => {
  const matches = [...home.matchAll(new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$`, "gm"))];
  assert.equal(matches.length, 1, name);
  return matches[0][0];
});
for (const relative of ["./LiveItemObserverOwnerFixture.brs", "../../../tests/roku/check_value.brs"]) {
  parts.push(readFileSync(new URL(relative, import.meta.url), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-live-item-observers-"));
try {
  parts.push(...liveCatalogCacheFunctions(source,parts));
    parts.push(...liveCatalogContextFunctions(source,parts));
  const program = join(dir, "probe.brs");
  const sourceCode = parts.join("\n");
  writeFileSync(program, phase === "green" ? sourceCode.replace("sub Main()", "sub Main()\n    m.testContextGuard = true") : sourceCode);
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.stderr, "");
  assert.equal(result.status, 0);
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? ["FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","PASS","PASS"] : phase === "ttl-red" ? [...Array(9).fill("PASS"),"FAIL","FAIL","FAIL","FAIL"] : Array(14).fill("PASS");
  assert.deepEqual(outcomes, expected);
  console.log(`SUMMARY ${outcomes.filter((x) => x === "PASS").length} PASS ${outcomes.filter((x) => x === "FAIL").length} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
