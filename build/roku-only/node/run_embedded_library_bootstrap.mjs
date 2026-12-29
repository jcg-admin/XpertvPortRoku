/** Reproduce los callbacks productivos con dobles, sin carga Roku nativa. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [interpreter, phase = "green"] = process.argv.slice(2);
assert.ok(interpreter && ["red", "green", "message-red"].includes(phase), "Pass the pinned brs interpreter");
const root = new URL("../../../", import.meta.url);
const source = "xupertv-app/src/components/BootstrapScene/BootstrapScene";
const work = mkdtempSync(join(tmpdir(), "xpr-library-callbacks-"));
try {
  const xml = readFileSync(new URL(source + ".xml", root), "utf8");
  assert.match(xml, /<field id="librarySignalOwner" type="node"/);
  assert.match(xml, /<Timer id="libraryDeadline" duration="6" repeat="false"/);
  const script = readFileSync(new URL(source + ".brs", root), "utf8");
  if (phase === "green") {
    assert.match(xml, /<Label id="bootstrapError" visible="false"/);
    assert.doesNotMatch(script, /\bSetFocus\s*\(/i);
  }
  const program = join(work, "bootstrap.brs");
  writeFileSync(program, [source + ".brs", "tests/roku/EmbeddedLibraryBootstrapFixture.brs"]
    .map(name => readFileSync(new URL(name, root), "utf8")).join("\n"));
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
  assert.deepEqual(marks, expected.map(label => (phase === "red" && label.endsWith("-detach") && !["ready-detach", "timer-detach", "no-loader-detach"].includes(label) || phase === "message-red" && label.endsWith("-message") && label !== "ready-message" ? "FAIL " : "PASS ") + label));
  console.log(marks.join("\n"));
} finally {
  rmSync(work, { recursive: true, force: true });
}
