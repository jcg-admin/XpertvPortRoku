/** Verifica la duración lógica del aviso con temporizadores sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const app = readFileSync(join(source, "components/HomeScreen.brs"), "utf8");
const code = ["ShowUiNotice", "OnUiNoticeHide"].map(name => {
  const found = [...app.matchAll(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "gm"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
}).join("\n");
const constructor = 'CreateObject("roSGNode", "Timer")';
assert.equal(code.split(constructor).length, 2);
const fixtures = ["UiNoticeOwnerFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-ui-notice-"));
try {
  const script = join(dir, "Probe.brs");
  writeFileSync(script, [code.replace(constructor, "NewNoticeTimer()"), ...fixtures].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  assert.deepEqual(marks, phase === "red" ? ["PASS", "FAIL", "FAIL", "FAIL"] : Array(4).fill("PASS"));
  assert.match(result.stdout, phase === "red" ? /FAILURES= 3\s*$/ : /FAILURES= 0\s*$/);
  console.log(`SUMMARY ${phase} ${marks.filter(mark => mark === "PASS").length} PASS ${phase === "red" ? 3 : 0} FAIL`);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
