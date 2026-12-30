/** Verifica el foco detrás de la ficha con una respuesta de códec controlada. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, mode] = process.argv.slice(2);
assert.ok(source && brs);
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
if (mode === "selection-module") {
  const xml = readFileSync(join(source, "components/HomeScreen/HomeScreen.xml"), "utf8");
  assert.match(xml, /pkg:\/source\/CatalogSelection\.brs/);
  assert.match(home, /ResolveCatalogSelection\(/);
}
const names = ["OnGridCodecProbeDone", "SyncGridCodecProbeScope", "ApplyVodFilter",
  "IsVodFilterContext", "ItemCode", "CloseVodDetail"];
if (home.includes("function IsHomeShelf(")) names.push("IsHomeShelf");
const code = names.map(name => {
  const match = home.match(new RegExp("^(sub|function) " + name +
    "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
});
for (const fixture of ["HistoryReturnFocusFixture.brs", "check_value.brs"]) {
  code.push(readFileSync(new URL("../../../tests/roku/" + fixture, import.meta.url), "utf8"));
}
const work = mkdtempSync(join(tmpdir(), "xpr-history-return-focus-"));
try {
  const file = join(work, "Probe.brs");
  if (home.includes("ResolveCatalogSelection(")) code.push(readFileSync(join(source, "source/CatalogSelection.brs"), "utf8"));
  writeFileSync(file, code.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, file], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]), ["PASS", "PASS", "PASS"]);
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally {
  rmSync(work, {recursive:true, force:true});
}
