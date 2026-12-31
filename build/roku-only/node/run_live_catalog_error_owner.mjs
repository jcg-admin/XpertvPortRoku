import {liveCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {dirname} from "node:path";
/** Ejecuta el callback real con nodos sintéticos; no abre conexiones. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, path, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const source = readFileSync(path, "utf8");
const nodes = [...source.matchAll(/^sub OnItemsError\([^(\r\n]*\)[\s\S]*?^end sub/gm)];
assert.equal(nodes.length, 1);
const lab = mkdtempSync(join(tmpdir(), "xpr-live-catalog-error-"));
try {
  const fixtureRoot = new URL("../../../tests/roku/", import.meta.url);
  writeFileSync(join(lab, "manifest"), "title=Catalog error ownership\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  const blocks = [nodes[0][0], ...["LiveCatalogErrorOwnerTests.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL(name, fixtureRoot), "utf8"))];
  blocks.push(...liveCatalogContextFunctions(join(dirname(path),"../.."),blocks));
  writeFileSync(entry, blocks.join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.equal(rows.length, 11);
  assert.equal(rows.filter((m) => m === "FAIL").length, phase === "red" ? 5 : 0);
} finally {
  rmSync(lab, {recursive:true, force:true});
}
