import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta el aviso de Favoritos con un reloj sintético. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [brs, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (p) => readFileSync(rokuHarnessURL(p, root), "utf8");
function routine(path, name) {
  const match = read(path).match(new RegExp("^sub " + name + "\\([^\\n]*\\n[\\s\\S]*?^end sub", "m"));
  assert.ok(match, name);
  return match[0];
}
const lab = mkdtempSync(join(tmpdir(), "xpr-favorite-toast-owner-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Favorite toast owner\nmajor_version=1\n");
  const entry = join(lab, "Probe.brs");
  writeFileSync(entry, [
    routine("roku:/components/HomeScreen/HomeScreen.brs", "ShowFavToast").replace('CreateObject("roSGNode", "Timer")', "FixtureTimer()"),
    routine("roku:/components/HomeScreen/HomeScreen.brs", "OnFavToastHide"),
    read("tests/roku/FavoriteToastOwnerTests.brs"),
    read("tests/roku/check_value.brs"),
  ].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]),
    phase === "red" ? ["PASS", "FAIL", "FAIL", "FAIL", "PASS"] : Array(5).fill("PASS"));
  assert.match(result.stdout, phase === "red" ? /^FAILURES=\s*3\s*$/m : /^FAILURES=\s*0\s*$/m);
} finally {
  rmSync(lab, {recursive:true, force:true});
}
