/** Verifica la intención de foco de una carga diferida, sin red. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "history-return"].includes(phase));
const app = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const routines = ["EnterContent", "MaybeEnterPending", "Move", "IsLiveSection"];
const historyReturn = phase === "history-return";
if (historyReturn) routines.push("MoveBack");
const code = routines.map(name => {
  const found = [...app.matchAll(new RegExp(
    "^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b", "gmi"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
});
if (historyReturn) code.push(readFileSync(join(source, "source/CatalogViewport.brs"), "utf8"));
code.push(`function IncludeHistoryReturn() as Boolean\nreturn ${historyReturn}\nend function`);
const fixtures = ["CatalogRailIntentFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-rail-intent-"));
try {
  const script = join(dir, "Probe.brs");
  writeFileSync(script, [...code, ...fixtures].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  assert.deepEqual(marks, phase === "red" ? ["PASS","PASS","FAIL","PASS","PASS"] :
    Array(historyReturn ? 7 : 5).fill("PASS"));
  assert.match(result.stdout, phase === "red" ? /FAILURES= 1\s*$/ : /FAILURES= 0\s*$/);
  console.log(`SUMMARY ${phase} ${marks.filter(mark => mark === "PASS").length} PASS ${phase === "red" ? 1 : 0} FAIL`);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
