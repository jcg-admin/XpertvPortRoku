/** Verifica la duración lógica del aviso con temporizadores sintéticos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "player-red", "player-green", "catalog-transfer-green"].includes(phase));
const player = phase.startsWith("player-");
const catalogTransfer = phase === "catalog-transfer-green";
const component = player ? "VideoPlayer" : "HomeScreen";
const names = player ? ["FlashAV", "HideAV"] : ["ShowUiNotice", "OnUiNoticeHide"];
const app = readFileSync(join(source, "components", player ? "VideoPlayer/VideoPlayer.brs" : "HomeScreen/HomeScreen.brs"), "utf8");
if (player && app.includes("sub ClearAvFeedback(")) names.push("ClearAvFeedback");
if (catalogTransfer) names.push("SetSection");
const code = names.map(name => {
  const found = [...app.matchAll(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "gm"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
}).join("\n");
const constructor = 'CreateObject("roSGNode", "Timer")';
assert.equal(code.split(constructor).length, 2);
const fixtures = [player ? "PlayerAvNoticeOwnerFixture.brs" : "UiNoticeOwnerFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-ui-notice-"));
try {
  const script = join(dir, "Probe.brs");
  writeFileSync(script, [code.replace(constructor, "NewNoticeTimer()"), `function IncludeCatalogTransfer() as Boolean\nreturn ${catalogTransfer}\nend function`, ...fixtures].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]);
  const expected = {
    red: ["PASS", "FAIL", "FAIL", "FAIL"],
    green: Array(4).fill("PASS"),
    "catalog-transfer-green": Array(6).fill("PASS"),
    "player-red": ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"],
    "player-green": Array(6).fill("PASS"),
  }[phase];
  assert.deepEqual(marks, expected);
  const failures = expected.filter(mark => mark === "FAIL").length;
  assert.equal(result.stdout.trim().split(/\r?\n/).pop(), "FAILURES= " + failures);
  console.log("SUMMARY " + phase + " " + (expected.length-failures) + " PASS " + failures + " FAIL");
} finally {
  rmSync(dir,{recursive:true,force:true});
}
