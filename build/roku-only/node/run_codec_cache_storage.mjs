/** Ejecuta el selector productivo con reportes sintéticos del nodo Video. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, file, phase = "green"] = process.argv.slice(2);
assert.ok(["red", "green", "repair-red", "repair-green"].includes(phase));
const repair = phase.startsWith("repair-");
const code = readFileSync(file, "utf8");
const bodies = ["CodecCache_LabelToCode", "CodecCache_Save"].map((name) => {
  const body = code.match(new RegExp("^(function|sub) " + name + "\\([^\\n]*\\n[\\s\\S]*?^end \\1", "m"))?.[0];
  assert.ok(body, name);
  return body.replace('CreateObject("roRegistrySection", "xuper_vod_codecs")', "FixtureRegistry()");
});
const root = mkdtempSync(join(tmpdir(), "xpr-codec-cache-storage-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies,
    `function CheckScopedStorage() as Boolean\nreturn ${phase === "green"}\nend function`,
    readFileSync(new URL(repair ? "../../../tests/roku/CodecCacheOrderRepairTests.brs" : "../../../tests/roku/CodecCacheStorageTests.brs", import.meta.url), "utf8"),
    readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  if (phase === "red") {
    assert.match(result.stdout, /PASS .*Valid existing codec remains/);
    assert.match(result.stderr, /push|not a function/i);
    assert.doesNotMatch(result.stdout, /FAILURES=/);
    console.log(result.stdout.trim());
    console.log(result.stderr.trim());
  } else {
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.deepEqual(outcomes, phase === "repair-red" ? ["FAIL", "FAIL", "PASS"]
    : Array(repair ? 3 : 6).fill("PASS"));
  assert.match(result.stdout, phase === "repair-red" ? /^FAILURES=\s*2\s*$/m : /^FAILURES=\s*0\s*$/m);
  }
} finally {
  rmSync(root, {recursive: true, force: true});
}
