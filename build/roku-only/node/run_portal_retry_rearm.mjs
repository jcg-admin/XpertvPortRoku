/** Ejecuta el callback del temporizador del Portal con dobles locales. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join} from "node:path";

const [interpreter, file, phase] = process.argv.slice(2);
assert.ok(["red", "green", "duplicates", "fire-red", "fire-green", "registration-red", "registration-green", "busy-red", "busy-green", "access-red", "access-green", "storage-red"].includes(phase));
const scene = readFileSync(file, "utf8");
const code = scene.includes("sub OnRetryTick(") ? scene :
  readFileSync(join(dirname(file), "PortalRetrySchedule.brs"), "utf8");
const names = ["RenewFailed", "OnRetryTick"];
if (code.includes("sub RetireRetryTimer(")) names.push("RetireRetryTimer");
const bodies = names.map((name) =>
  code.match(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "m"))?.[0]
      ?.replaceAll('CreateObject("roSGNode", "Timer")', "FixtureNewTimer()"));
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-portal-retry-rearm-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local Portal retry model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies,
    ...["PortalRetryRearmTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkDuplicates = " + (phase === "duplicates") + "\n    m.checkFireCleanup = " + phase.startsWith("fire-") + "\n    m.checkRegistration = " + phase.startsWith("registration-") + "\n    m.checkAllocation = " + (phase === "registration-green") + "\n    m.checkBusy = " + phase.startsWith("busy-") + "\n    m.checkAccess = " + (phase.startsWith("access-") || phase==="storage-red") + "\n    m.checkSessionStorage = " + (phase==="storage-red" || phase==="access-green"))),
  ].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  if (phase.startsWith("access-") || phase==="storage-red") {
    const storage=phase==="access-green"||phase==="storage-red";
    assert.deepEqual(outcomes, [...Array(7).fill("PASS"), ...Array(4).fill(phase === "access-red" ? "FAIL" : "PASS"), ...(storage?[phase==="storage-red"?"FAIL":"PASS"]:[]), "PASS", "PASS"]);
  } else if (phase.startsWith("busy-")) {
    assert.deepEqual(outcomes, [...Array(7).fill("PASS"), ...Array(2).fill(phase === "busy-red" ? "FAIL" : "PASS")]);
    assert.match(result.stdout, phase === "busy-red" ? /^FAILURES=\s*2$/m : /^FAILURES=\s*0$/m);
  } else if (phase.startsWith("registration-")) {
    assert.deepEqual(outcomes, [...Array(7).fill("PASS"),
      ...Array(2).fill(phase === "registration-red" ? "FAIL" : "PASS"), "PASS",
      ...(phase === "registration-green" ? ["PASS"] : [])]);
  } else if (phase.startsWith("fire-")) {
    assert.deepEqual(outcomes, [...Array(7).fill("PASS"), phase === "fire-red" ? "FAIL" : "PASS"]);
    assert.match(result.stdout, phase === "fire-red" ? /^FAILURES=\s*1$/m : /^FAILURES=\s*0$/m);
  } else assert.deepEqual(outcomes, phase === "red" ? ["PASS", "PASS", "FAIL", "FAIL", "PASS", "PASS", "PASS"] : Array(phase === "duplicates" ? 9 : 7).fill("PASS"));
} finally {
  rmSync(root, {recursive: true, force: true});
}
