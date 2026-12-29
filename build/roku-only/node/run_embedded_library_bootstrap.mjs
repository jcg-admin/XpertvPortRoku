/** Reproduce los callbacks productivos con dobles, sin carga Roku nativa. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { runDirectedBrs } from "./directed_brs.mjs";

const [interpreter, phase = "green", ...gitTarget] = process.argv.slice(2);
assert.ok(interpreter && ["red", "green", "message-red", "owner-red", "diagnostics-red"].includes(phase), "Pass the pinned brs interpreter");
const root = new URL("../../../", import.meta.url);
const source = "xupertv-app/src/components/BootstrapScene/BootstrapScene";
const revision = gitTarget[1];
assert.ok(gitTarget.length === 0 || (gitTarget.length === 2 &&
  gitTarget[0] === "--revision" && /^[a-f0-9]{40}$/.test(revision)), "Expected an exact Git revision");

function readHostSource(extension) {
  const path = source + extension;
  if (!revision) return readFileSync(new URL(path, root), "utf8");
  const blob = spawnSync("git", ["cat-file", "blob", revision + ":" + path], {
    cwd: root, encoding: "utf8", timeout: 10000,
  });
  assert.ifError(blob.error);
  assert.equal(blob.status, 0, blob.stderr);
  assert.equal(blob.stderr, "");
  return blob.stdout;
}

const work = mkdtempSync(join(tmpdir(), "xpr-library-callbacks-"));
try {
  const xml = readHostSource(".xml");
  assert.match(xml, /<field id="librarySignalOwner" type="node"/);
  assert.match(xml, /<Timer id="libraryDeadline" duration="6" repeat="false"/);
  let script = readHostSource(".brs");
  if (phase === "green") {
    assert.match(xml, /<field id="bootstrapCode" type="string"\s*\/>/);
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
  const result = runDirectedBrs(interpreter, ["-r", work, program], {
    encoding: "utf8", timeout: 10000,
  });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const lines = result.stdout.trim().split(/\r?\n/);
  const marks = lines.filter(line => !line.startsWith("[XPR_BOOTSTRAP] "));
  const expected = ["ready", "invalid-child", "refused", "wrong-type", "missing-ack", "timeout", "failure"].flatMap(caseName =>
    [caseName + "-local", caseName, caseName + "-activation", caseName + "-retired", caseName + "-detach", caseName + "-message", caseName + "-code"]);
  expected.push("observer", "observer-detach", "observer-message", "observer-code", "timer", "timer-detach", "timer-message", "timer-code",
    "no-loader", "no-loader-detach", "no-loader-message", "no-loader-code");
  for (const label of ["foreign-loader", "foreign-timer"]) {
    expected.push(label + "-local", label + "-owner", label,
      label + "-activation", label + "-retired", label + "-detach", label + "-message", label + "-code");
  }
  const ownerFailures = new Set(["foreign-loader-owner", "foreign-timer-owner", "foreign-timer",
    "foreign-timer-activation", "foreign-timer-detach", "foreign-timer-message"]);
  const legacyDetachPasses = ["ready-detach", "timer-detach", "no-loader-detach",
    "foreign-loader-detach", "foreign-timer-detach"];
  const expectedFailure = (label) => {
    if (phase !== "green" && label.endsWith("-code")) return true;
    if (!["green", "diagnostics-red"].includes(phase) && ownerFailures.has(label)) return true;
    if (phase === "red" && label.endsWith("-detach") && !legacyDetachPasses.includes(label)) return true;
    return phase === "message-red" && label.endsWith("-message") &&
      !["ready-message", "foreign-loader-message"].includes(label);
  };
  assert.deepEqual(marks, expected.map(label => (expectedFailure(label) ? "FAIL " : "PASS ") + label));
  const diagnostics = lines.filter(line => line.startsWith("[XPR_BOOTSTRAP] "));
  const codes = ["000", "005", "006", "006", "006", "004", "003", "002", "001", "002", "000", "000"];
  if (phase === "green") {
    assert.equal(diagnostics.length, codes.length, "Exactly one terminal diagnostic per scenario");
    diagnostics.forEach((line, index) => {
      assert.match(line, new RegExp("^\\[XPR_BOOTSTRAP\\] code=BOOT-" + codes[index]
        + " load=(none|loading|ready|failed|unknown)$"));
    });
    assert.equal(diagnostics[5], "[XPR_BOOTSTRAP] code=BOOT-004 load=loading");
  }
  console.log(marks.join("\n"));
} finally {
  rmSync(work, { recursive: true, force: true });
}
