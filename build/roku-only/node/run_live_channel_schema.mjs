import {liveCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import {dirname} from "node:path";
/** Ejecuta el callback real con filas y nodos sintéticos; no abre conexiones. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, statSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [first, second, phase] = process.argv.slice(2);
assert.ok(first && second && ["red", "green"].includes(phase));
// Se conserva la invocación histórica y se admite la fase dirigida de CI.
const directed = statSync(first).isDirectory();
const interpreter = directed ? second : first;
const path = directed ? join(first, "components/HomeScreen/HomeScreen.brs") : second;
const source = readFileSync(path, "utf8");
const callbacks = source.match(/^sub OnItemsResp\([^\r\n]*\)[\s\S]*?^end sub/m);
const shape = source.match(/^function LiveCategoryArray\([^\r\n]*\)[\s\S]*?^end function/m);
assert.ok(callbacks && shape);
const cachePolicy = source.match(/^function StoreCatalogCacheEntry\([^\r\n]*\)[\s\S]*?^end function/m);
const lab = mkdtempSync(join(tmpdir(), "xpr-live-channel-schema-"));
try {
  const fixtureRoot = new URL("../../../tests/roku/", import.meta.url);
  writeFileSync(join(lab, "manifest"), "title=Live channel schema\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  const fixtureBlocks = [callbacks[0], shape[0], ...(cachePolicy ? [cachePolicy[0]] : []), ...["LiveChannelSchemaTests.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL(name, fixtureRoot), "utf8"))];
  const sourceRoot = join(dirname(path),"../..");
  fixtureBlocks.push(...liveCatalogCacheFunctions(sourceRoot,fixtureBlocks));
  fixtureBlocks.push(...liveCatalogContextFunctions(sourceRoot,fixtureBlocks));
  writeFileSync(entry,fixtureBlocks.join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(rows.length, 16);
  const failures = rows.filter(row => row[1] === "FAIL").map(row => JSON.parse(row[2]).label);
  if (phase === "green") assert.deepEqual(failures, []);
  else assert.deepEqual(failures, [
    "Absent aliases report invalid list",
    "Absent aliases preserve valid cached rows",
    "Absent aliases preserve visible rows and focus",
  ]);
} finally {
  rmSync(lab, {recursive:true, force:true});
}
