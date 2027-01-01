import {readPortalSource} from "./portal_source_locator.mjs";
/** Verifica parser y cooldown productivos, con registro, escena y reloj dobles. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [interpreter, sourceRoot, phase] = process.argv.slice(2);
assert.ok(["red", "green", "shape-red", "shape-green", "blank-red", "blank-green", "boundary-baseline", "boundary-green", "signal-owner", "cooldown-storage-red", "cooldown-storage-green","cooldown-rollback-red","cooldown-initial-red","boxed-code-red","boxed-code-green","boxed-code-native"].includes(phase));
const source = (path) => readPortalSource(sourceRoot, path);
const extract = (text, name) => text.match(new RegExp("^function " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end function", "m"))?.[0];
const signalOwner = phase === "signal-owner";
const boundary = phase.startsWith("boundary-");
const portalApi = source("PortalApi.brs");
const owner = extract(portalApi, "Api_PortalSignalOwner");
const boxed = phase.startsWith("boxed-code-");
let classifier = extract(portalApi, "Api_ReadReturnCode");
if (boxed && phase !== "boxed-code-native") {
  const adapted = classifier.replace("LCase(Type(outer.returnCode))", "LCase(FixtureReturnCodeType(outer.returnCode))");
  assert.notEqual(adapted, classifier, "Use only the explicit firmware Type alias seam");
  classifier = adapted;
}
if (phase === "boundary-green") {
  assert.ok(classifier, "Missing pure Portal envelope classifier");
  assert.doesNotMatch(classifier, /\bm\.|\bv4a\d/);
}
const parser = extract(portalApi, "Api_ParseOp");
const sessionSource=source("PortalSessionState.brs");
const cooldown = extract(sessionSource, "v4a37");
const storageHelpers=["IsPortalSessionStorageFlag","PortalSessionStorageUnavailable","ValidPortalCooldownTimestamp","RestorePortalSessionRecord"].map(name=>extract(sessionSource,name)).filter(Boolean);
assert.ok(parser && cooldown);
const support = cooldown
  .replace(/^    reg = CreateObject\(.+$/m, "    reg = FixtureRegistry()")
  .replace(/^    now = CreateObject\(.+\.AsSeconds\(\)$/m, "    now = FixtureClockSeconds()")
  .replace(/^    clock = CreateObject\(.+$/m, "    clock = FixtureClock()");
assert.match(support, /FixtureRegistry\(\)/);
assert.match(support, /FixtureClock(?:Seconds)?\(\)/);
const root = mkdtempSync(join(tmpdir(), "xpr-portal-scene-recovery-"));
try {
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    owner ?? "", classifier ?? "", parser, support, ...storageHelpers,
    ...["PortalSceneRecoveryTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkBoxedCode = " + boxed + "\n    m.checkShape = " + (boundary || phase.startsWith("shape-") || phase.startsWith("blank-")) + "\n    m.checkBlankCodes = " + (boundary || phase.startsWith("blank-")) + "\n    m.checkBoundary = " + boundary + "\n    m.checkSignalOwner = " + signalOwner + "\n    m.checkCooldownStorage = " + phase.startsWith("cooldown-storage-") + "\n    m.checkRegistryUnavailable = " + (phase==="cooldown-storage-green") + "\n    m.checkCooldownRollback = " + (phase==="cooldown-storage-green" || phase==="cooldown-rollback-red") + "\n    m.checkCooldownRestore = " + (phase==="cooldown-storage-green") + "\n    m.checkCooldownInitialRollback = " + (phase==="cooldown-storage-green" || phase==="cooldown-initial-red"))),
  ].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", root, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((outcome) => outcome[1]);
  const expected = phase === "red" ? ["PASS", "FAIL", "FAIL", "PASS", "PASS", "PASS", "PASS"] : Array(7).fill("PASS");
  if (phase.startsWith("shape-")) expected.push(...Array(3).fill(phase === "shape-red" ? "FAIL" : "PASS"));
  if (phase.startsWith("blank-")) expected.push("PASS", "PASS", "PASS",
    ...Array(2).fill(phase === "blank-red" ? "FAIL" : "PASS"));
  if (boxed) {
    if (phase === "boxed-code-red") expected[6] = "FAIL";
    expected.push(...(phase === "boxed-code-red" ? ["FAIL","FAIL","FAIL","FAIL","FAIL","PASS","PASS","PASS","PASS"] : Array(9).fill("PASS")));
  }
  if (boundary) expected.push(...Array(17).fill("PASS"));
  if (signalOwner) expected.push(...Array(5).fill("PASS"));
  if (phase==="cooldown-storage-red") expected.push("FAIL","FAIL","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL");
  if (phase==="cooldown-storage-green") expected.push(...Array(11).fill("PASS"));
  if (phase==="cooldown-rollback-red") expected.push("PASS","FAIL","FAIL","PASS","PASS","FAIL","FAIL","PASS","PASS","PASS","PASS");
  if (phase==="cooldown-storage-green") expected.push(...Array(11).fill("PASS"));
  if (phase==="cooldown-initial-red") expected.push(...Array(4).fill(["PASS","FAIL","FAIL"]).flat(),"PASS","PASS");
  if (phase==="cooldown-storage-green") expected.push(...Array(14).fill("PASS"));
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + expected.filter(row => row === "FAIL").length + "\\s*$", "m"));
} finally {
  rmSync(root, { recursive: true, force: true });
}
