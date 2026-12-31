import {sceneSourceRoot} from "./scene_source_locator.mjs";
/** Ejecuta la renovación de fuente productiva con temporizadores y transporte dobles. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";

const [interpreter, sceneFile, phase] = process.argv.slice(2);
assert.ok(["red", "pending-red", "green", "blank-red", "blank-green", "terminal-denial", "backoff-cycle-red", "backoff-cycle-green"].includes(phase));
const scene = readFileSync(sceneFile, "utf8");
const retry = readFileSync(join(dirname(sceneFile), "PortalRetrySchedule.brs"), "utf8");
const extract = (body, name) =>
  body.match(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "m"))?.[0];
const bodies = [extract(scene, "OnSessionStale"), extract(scene, "OnRenewActive"), extract(scene, "OnRenewError"), retry];
if (scene.includes("sub RetireOwnedPlaybackContext(")) bodies.push(extract(scene,"RetireOwnedPlaybackContext"));
assert.ok(bodies.every(Boolean));
if (scene.includes("BuildVerifiedWatchScope(")) bodies.push(readFileSync(join(sceneSourceRoot(sceneFile),"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8"));
const root = mkdtempSync(join(tmpdir(), "xpr-portal-stale-recovery-"));
try {
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies.map((body) => body.replaceAll('CreateObject("roSGNode", "Timer")', "FixtureNewTimer()")),
    ...["PortalStaleRecoveryTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkHttpRearm = " + (["green", "blank-red", "blank-green", "terminal-denial"].includes(phase)) + "\n    m.checkBlankUser = " + phase.startsWith("blank-") + "\n    m.checkTerminalDenial = " + (phase === "terminal-denial") + "\n    m.checkBackoffCycle = " + phase.startsWith("backoff-cycle-"))),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((outcome) => outcome[1]);
  console.log(result.stdout.trim());
  const expectedByPhase = {
    red: ["PASS", "PASS", "FAIL", "PASS", "FAIL", "PASS", "PASS", "PASS"],
    "pending-red": ["PASS", "PASS", "PASS", "PASS", "FAIL", "PASS", "PASS", "FAIL"],
    green: Array(11).fill("PASS"),
    "blank-red": [...Array(11).fill("PASS"), "FAIL"],
    "blank-green": Array(12).fill("PASS"),
    "terminal-denial": Array(14).fill("PASS"),
    "backoff-cycle-red": [...Array(16).fill("PASS"), "FAIL", "FAIL", "PASS", "PASS"],
    "backoff-cycle-green": Array(20).fill("PASS"),
  };
  const expected = expectedByPhase[phase];
  assert.deepEqual(outcomes, expected);
  assert.match(result.stdout, new RegExp("^FAILURES=\\s*" + expected.filter((outcome) => outcome === "FAIL").length + "\\s*$", "m"));
} finally {
  rmSync(root, { recursive: true, force: true });
}
