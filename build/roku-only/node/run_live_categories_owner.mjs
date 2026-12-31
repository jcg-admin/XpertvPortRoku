import {liveCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {runDirectedBrs} from "./directed_brs.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import {dirname} from "node:path";
/** Ejecuta el consumo de categorías Live con dobles locales. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, file, phase] = process.argv.slice(2);
assert.ok(["red", "columns-red", "green", "columns-pending-green", "columns-cache-green", "columns-cache-red", "columns-observer"].includes(phase));
const code = readFileSync(file, "utf8");
const bodies = [
  code.match(/^sub OnCategoriesResp\(event as Object\)[\s\S]*?^end sub/m)?.[0],
  code.match(/^sub OnCategoriesError\(event as Object\)[\s\S]*?^end sub/m)?.[0],
  code.match(/^function LiveCategoryArray\(value as Dynamic\)[\s\S]*?^end function/m)?.[0],
];
if (phase !== "red") {
  for (const name of ["Select_", "SetGridError"]) {
    bodies.push(code.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "m"))?.[0]);
  }
}
const cacheCase = phase.startsWith("columns-cache-");
const observerCase = phase === "columns-observer";
const reused = ["LoadCategoriesForSection", "SetSection", "InjectFavCategory", "IsFavCat"];
if (cacheCase || observerCase) {
  for (const name of reused) {
    bodies.push(code.match(new RegExp("^(sub|function) " + name
      + "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"))?.[0]);
  }
}
const cachePolicy = code.match(/^function StoreCatalogCacheEntry\([^\r\n]*\)[\s\S]*?^end function/m);
if (cachePolicy) bodies.push(cachePolicy[0]);
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-live-categories-owner-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local Live categories model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  const fixtureBlocks = [
    ...bodies,
    `function IncludeColumnCacheCase() as Boolean\nreturn ${cacheCase}\nend function`,
    `function IncludePendingColumnsCase() as Boolean\nreturn ${phase === "columns-pending-green"}\nend function`,
    `function IncludeColumnObserverCase() as Boolean\nreturn ${observerCase}\nend function`,
    ...["LiveCategoriesOwnerTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace((cacheCase || observerCase) ? /^(sub|function) (?:LoadCategoriesForSection|InjectFavCategory|IsFavCat)\([^\n]*\)[\s\S]*?^end \1\n/gm : /$a/, "")
        .replace(phase === "red" ? "    CheckColumnFailureAndRetry()" : "sub SetGridError(op as String, payload as Dynamic)\n    m.gridState = \"error\"\nend sub", "")),
  ];
  const rootSource=join(dirname(file),"../..");
  fixtureBlocks.push(...liveCatalogCacheFunctions(rootSource,fixtureBlocks));
  fixtureBlocks.push(...liveCatalogContextFunctions(rootSource,fixtureBlocks));
  writeFileSync(script,fixtureBlocks.join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL", "FAIL", "FAIL", "FAIL"] :
    phase === "columns-red" ? [...Array(4).fill("PASS"), "FAIL", "FAIL", "PASS", "FAIL", "PASS", "PASS", "PASS"] :
    phase === "columns-cache-red" ? [...Array(4).fill("PASS"),"FAIL"] : Array(observerCase ? 7 : cacheCase ? 5 : phase === "columns-pending-green" ? 13 : 11).fill("PASS"));
} finally {
  rmSync(root, {recursive: true, force: true});
}
