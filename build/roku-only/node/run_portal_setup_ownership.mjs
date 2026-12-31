import {sceneSourceRoot} from "./scene_source_locator.mjs";
/** Reproduce el relevo de setup con nodos y transporte dobles. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";

const [interpreter, sceneFile, phase] = process.argv.slice(2);
assert.ok(["red", "green", "diagnostic-red", "observer-red", "observer-green", "handoff-red", "handoff-green", "envelope-red", "envelope-green", "conflict-green", "privacy-green", "registration-red", "registration-green", "decoded-registration", "setup-keys", "startup-budget-red"].includes(phase));
const scene = readFileSync(sceneFile, "utf8");
const retry = readFileSync(join(dirname(sceneFile), "PortalRetrySchedule.brs"), "utf8");
const extract = (name) => scene.match(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "m"))?.[0];
const names = ["ShowSetup", "RegisterAccount", "OnRenewError"];
if (scene.includes("sub RetireOwnedPlaybackContext(")) names.push("RetireOwnedPlaybackContext");
if (phase !== "red") names.push("OnRenewSnToken");
if (scene.includes("sub RetirePortalSetupWork(")) names.push("RetirePortalSetupWork");
const bodies = [...names.map(extract), retry];
if (phase === "setup-keys" || phase === "startup-budget-red") bodies.push(scene.match(/^function onKeyEvent\([^\n]*\)[\s\S]*?^end function/m)?.[0]);
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-portal-setup-ownership-"));
try {
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies.map((body) => body.replaceAll('CreateObject("roSGNode", "Timer")', "FixtureNewTimer()")),
    ...["PortalSetupOwnershipTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkLateSuccess = " + (phase !== "red") + "\n    m.checkFailedObservers = " + phase.startsWith("observer-") + "\n    m.checkHandoffObservers = " + phase.startsWith("handoff-") + "\n    m.checkEnvelopeDiagnosis = " + phase.startsWith("envelope-") + "\n    m.checkConflictDiagnosis = " + (phase === "conflict-green") + "\n    m.checkPrivateError = " + (phase === "privacy-green") + "\n    m.checkRegistration = " + phase.startsWith("registration-") + "\n    m.checkDecodedRegistration = " + (phase === "decoded-registration") + "\n    m.checkSetupKeys = " + (phase === "setup-keys" || phase === "startup-budget-red"))),
  ].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", root, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((outcome) => outcome[1]);
  console.log(result.stdout.trim());
  const expected = phase === "red" ? ["FAIL", "FAIL", "FAIL", "PASS", "FAIL", "PASS", "FAIL", "PASS"] : Array(17).fill("PASS");
  if (phase === "diagnostic-red") expected.fill("FAIL", 13, 16);
  if (phase.startsWith("observer-")) expected.push(...Array(2).fill(phase === "observer-red" ? "FAIL" : "PASS"));
  if (phase.startsWith("handoff-")) expected.push(...Array(2).fill(phase === "handoff-red" ? "FAIL" : "PASS"));
  if (phase.startsWith("envelope-")) expected.push(...Array(2).fill(phase === "envelope-red" ? "FAIL" : "PASS"));
  if (phase === "conflict-green") expected.push("PASS");
  if (phase === "privacy-green") expected.push("PASS", "PASS");
  if (phase.startsWith("registration-")) expected.push(...Array(4).fill(phase === "registration-red" ? "FAIL" : "PASS"));
  if (phase === "decoded-registration") expected.push(...Array(5).fill("PASS"));
  if (phase === "setup-keys" || phase === "startup-budget-red") expected.push(...Array(17).fill("PASS"), ...Array(3).fill(phase === "startup-budget-red" ? "FAIL" : "PASS"), "PASS", "PASS");
  assert.deepEqual(outcomes, expected);
  if (phase === "setup-keys") {
    const setup = readFileSync(join(sceneSourceRoot(sceneFile), "components/SetupScreen.xml"), "utf8");
    assert.ok(setup.indexOf('</Group>') < setup.indexOf('id="setupHint"'), "Status must be outside busyGroup");
  }
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + (expected.filter((result) => result === "FAIL").length) + "\\s*$", "m"));
} finally {
  rmSync(root, { recursive: true, force: true });
}
