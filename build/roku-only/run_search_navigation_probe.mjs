/** Ejecuta callbacks productivos con eventos y foco simulados, sin Roku. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red"].includes(phase));
const app = readFileSync(source, "utf8");
const code = ["EnterContent", "OnSearchClosed"].map((name) => {
  const match = app.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "im"));
  assert.ok(match, name);
  return match[0];
});
// Las preimágenes históricas todavía no tienen el retiro de catálogo.
const retireCatalog = app.match(/^sub RetireCatalogItemTask\([^\n]*\)[\s\S]*?^end sub/im);
if (retireCatalog) code.push(retireCatalog[0]);
const base = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-search-focus-"));
try {
  writeFileSync(join(work, "manifest"), "title=Search focus probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [...code, ...["search_navigation_fixture.brs", "check_value.brs"].map(
    (name) => readFileSync(new URL(name, base), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.deepEqual(observed, phase === "green" ? Array(7).fill("PASS") :
    ["FAIL", "FAIL", "PASS", "PASS", "FAIL", "PASS", "PASS"]);
} finally {
  rmSync(work, {recursive:true,force:true});
}
