/** Ejecuta ProbeOp con transporte y protocolo simulados; no hay red. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, path, phase] = process.argv.slice(2);
assert.ok(["red", "green", "payload-red", "payload-green", "foreign-red", "foreign-green"].includes(phase));
let code = readFileSync(path, "utf8").match(/^function ProbeOp\([^(\r\n]*\)[\s\S]*?^end function/m)?.[0];
assert.ok(code);
for (const [original, fixture] of [
  ['CreateObject("roMessagePort")', "{}"],
  ["wait(6500, port)", "WaitProbe(6500, port)"],
  ['type(msg) = "roUrlEvent"', "msg.syntheticUrlEvent = true"],
]) {
  assert.equal(code.split(original).length, 2, original);
  code = code.replace(original, fixture);
}
const tests = new URL("../../../tests/roku/", import.meta.url);
const lab = mkdtempSync(join(tmpdir(), "xpr-codec-portal-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Codec transport probe\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  const fragments = ["catalog_timeout/TransportFixture.brs", "CodecPortalPolicyTests.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL(name, tests), "utf8"));
  fragments[0] = fragments[0].split("sub Main()")[0];
  const payloadCases = phase.startsWith("payload-");
  const foreignCases = phase.startsWith("foreign-");
  fragments[1] = fragments[1].replace("m.failures = 0", "m.failures = 0\n    m.checkPayloadPreference = " + payloadCases
    + "\n    m.checkForeignEvent = " + foreignCases);
  writeFileSync(entry, [code, ...fragments].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  if (phase !== "red") assert.equal(result.stderr, "");
  else assert.match(result.stderr.trim(), /^BRIGHTSCRIPT: ERROR: ParseJSON:[^\n]*$/);
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  if (foreignCases) {
    const expected = Array(19).fill("PASS");
    if (phase === "foreign-red") expected[15] = "FAIL";
    assert.deepEqual(outcomes, expected);
  } else if (payloadCases) {
    const expected = [...Array(15).fill("PASS"), ...Array(3).fill(phase === "payload-red" ? "FAIL" : "PASS")];
    assert.deepEqual(outcomes, expected);
  } else {
    assert.equal(outcomes.length, 15);
    assert.equal(outcomes.filter((mark) => mark === "FAIL").length, phase === "red" ? 11 : 0);
  }
} finally {
  rmSync(lab, {recursive: true, force: true});
}
