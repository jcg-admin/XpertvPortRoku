/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red", "snapshot-red", "catalog-cancel", "button-index-green", "dialog-setup-red", "dialog-setup-green"].includes(phase));
const app = readFileSync(source, "utf8");
const verifySetup = ["dialog-setup-red", "dialog-setup-green"].includes(phase);
const symbols = ["OnSearchText", "OnSearchButton", "OnSearchClosed"];
if (verifySetup) symbols.push("ShowSearchDialog");
const code = symbols.map((name) => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0].replace(/CreateObject\("roSGNode",\s*"(?:Standard)?KeyboardDialog"\)/g, "CreateFixtureSearchDialog()");
});
if (code.join("\n").includes("NonnegativeVodCatalogInteger(")) code.push(readFileSync(join(dirname(source),"../../source/VodCatalogPageNumber.brs"),"utf8"));
// Las preimágenes históricas todavía no tienen el retiro de catálogo.
const retireCatalog = app.match(/^sub RetireCatalogItemTask\([^\n]*\)[\s\S]*?^end sub/im);
if (retireCatalog) code.push(retireCatalog[0]);
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-search-focus-"));
try {
  writeFileSync(join(work, "manifest"), "title=Search focus probe\nmajor_version=1\n");
  const catalogCancel = phase === "catalog-cancel";
  const verifyButtons = phase === "button-index-green";
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, `function IncludeSearchDialogSetup() as Boolean\nreturn ${verifySetup}\nend function`, `function IncludeSearchButtonIndex() as Boolean\nreturn ${verifyButtons}\nend function`, `function IncludeCatalogCancelCase() as Boolean\nreturn ${catalogCancel}\nend function`, `function IncludeSearchSnapshotCases() as Boolean\nreturn ${phase !== "red"}\nend function`, ...["SearchFocusFixture.brs", "check_value.brs"].map(
    (name) => readFileSync(new URL(name, base), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  const expected = phase === "red" ? Array(8).fill("FAIL") : [
    ...Array(8).fill("PASS"), phase === "snapshot-red" ? "FAIL" : "PASS", "PASS",
  ];
  if (catalogCancel) expected.push("PASS", "PASS", "PASS");
  if (verifyButtons) expected.push("PASS", "PASS", "PASS");
  if (verifySetup) expected.push(...Array(6).fill(phase === "dialog-setup-red" ? "FAIL" : "PASS"), "PASS", "PASS");
  assert.deepEqual(observed, expected);
} finally {
  rmSync(work, {recursive:true,force:true});
}
