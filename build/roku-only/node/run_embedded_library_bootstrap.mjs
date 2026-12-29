/** Reproduce los callbacks productivos con dobles, sin carga Roku nativa. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [interpreter, phase = "green"] = process.argv.slice(2);
assert.ok(interpreter && ["red", "green", "message-red", "owner-red"].includes(phase), "Pass the pinned brs interpreter");
const root = new URL("../../../", import.meta.url);
const source = "xupertv-app/src/components/BootstrapScene/BootstrapScene";
const work = mkdtempSync(join(tmpdir(), "xpr-library-callbacks-"));
try {
  const xml = readFileSync(new URL(source + ".xml", root), "utf8");
  assert.match(xml, /<field id="librarySignalOwner" type="node"/);
  assert.match(xml, /<Timer id="libraryDeadline" duration="6" repeat="false"/);
  let script = readFileSync(new URL(source + ".brs", root), "utf8");
  if (phase === "green") {
    assert.match(xml, /<Label id="bootstrapError" visible="false"/);
    assert.doesNotMatch(script, /\bSetFocus\s*\(/i);
  }
  const program = join(work, "bootstrap.brs");
  if (phase !== "green") {
    // Adapta la firma antigua del doble sin cambiar la lógica que decide.
    script = script.replace(/sub (OnLibraryLoadStatus|OnLibraryTimeout)\(\)/g,
      "sub $1(event as Object)");
  }
  const fixture = readFileSync(new URL("tests/roku/EmbeddedLibraryBootstrapFixture.brs", root), "utf8");
  writeFileSync(program, [script, fixture].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", work, program], {
    encoding: "utf8", timeout: 10000,
  });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const marks = result.stdout.trim().split(/\r?\n/);
  const expected = ["ready", "invalid-child", "refused", "wrong-type", "missing-ack", "timeout", "failure"].flatMap(caseName =>
    [caseName + "-local", caseName, caseName + "-activation", caseName + "-retired", caseName + "-detach", caseName + "-message"]);
  expected.push("observer", "observer-detach", "observer-message", "timer", "timer-detach", "timer-message", "no-loader", "no-loader-detach", "no-loader-message");
  for (const label of ["foreign-loader", "foreign-timer"]) {
    expected.push(label + "-local", label + "-owner", label,
      label + "-activation", label + "-retired", label + "-detach", label + "-message");
  }
  const ownerFailures = new Set(["foreign-loader-owner", "foreign-timer-owner", "foreign-timer",
    "foreign-timer-activation", "foreign-timer-detach", "foreign-timer-message"]);
  const legacyDetachPasses = ["ready-detach", "timer-detach", "no-loader-detach",
    "foreign-loader-detach", "foreign-timer-detach"];
  const expectedFailure = (label) => {
    if (phase !== "green" && ownerFailures.has(label)) return true;
    if (phase === "red" && label.endsWith("-detach") && !legacyDetachPasses.includes(label)) return true;
    return phase === "message-red" && label.endsWith("-message") &&
      !["ready-message", "foreign-loader-message"].includes(label);
  };
  assert.deepEqual(marks, expected.map(label => (expectedFailure(label) ? "FAIL " : "PASS ") + label));
  console.log(marks.join("\n"));
} finally {
  rmSync(work, { recursive: true, force: true });
}
