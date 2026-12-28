/** Verifica parser y cooldown productivos, con registro, escena y reloj dobles. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [interpreter, sourceRoot, phase] = process.argv.slice(2);
assert.ok(["red", "green", "shape-red", "shape-green", "blank-red", "blank-green", "boundary-baseline", "boundary-green", "signal-owner"].includes(phase));
const source = (path) => readFileSync(join(sourceRoot, "source", path), "utf8");
const extract = (text, name) => text.match(new RegExp("^function " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end function", "m"))?.[0];
const signalOwner = phase === "signal-owner";
const boundary = phase.startsWith("boundary-");
const portalApi = source("PortalApi.brs");
const owner = extract(portalApi, "Api_PortalSignalOwner");
const classifier = extract(portalApi, "Api_ReadReturnCode");
if (phase === "boundary-green") {
  assert.ok(classifier, "Missing pure Portal envelope classifier");
  assert.doesNotMatch(classifier, /\bm\.|\bv4a\d/);
}
const parser = extract(portalApi, "Api_ParseOp");
const cooldown = extract(source("PortalSessionState.brs"), "v4a37");
assert.ok(parser && cooldown);
const support = cooldown
  .replace(/^    reg = CreateObject\(.+$/m, "    reg = FixtureRegistry()")
  .replace(/^    now = CreateObject\(.+\.AsSeconds\(\)$/m, "    now = FixtureClockSeconds()");
assert.match(support, /FixtureRegistry\(\)/);
assert.match(support, /FixtureClockSeconds\(\)/);
const root = mkdtempSync(join(tmpdir(), "xpr-portal-scene-recovery-"));
try {
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    owner ?? "", classifier ?? "", parser, support,
    ...["PortalSceneRecoveryTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkShape = " + (boundary || phase.startsWith("shape-") || phase.startsWith("blank-")) + "\n    m.checkBlankCodes = " + (boundary || phase.startsWith("blank-")) + "\n    m.checkBoundary = " + boundary + "\n    m.checkSignalOwner = " + signalOwner)),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((outcome) => outcome[1]);
  const expected = phase === "red" ? ["PASS", "FAIL", "FAIL", "PASS", "PASS", "PASS", "PASS"] : Array(7).fill("PASS");
  if (phase.startsWith("shape-")) expected.push(...Array(3).fill(phase === "shape-red" ? "FAIL" : "PASS"));
  if (phase.startsWith("blank-")) expected.push("PASS", "PASS", "PASS",
    ...Array(2).fill(phase === "blank-red" ? "FAIL" : "PASS"));
  if (boundary) expected.push(...Array(17).fill("PASS"));
  if (signalOwner) expected.push(...Array(5).fill("PASS"));
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + expected.filter(row => row === "FAIL").length + "\\s*$", "m"));
} finally {
  rmSync(root, { recursive: true, force: true });
}
