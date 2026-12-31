/** Reproduce los callbacks productivos con dobles, sin carga Roku nativa. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { runDirectedBrs } from "./directed_brs.mjs";

const [interpreter, phase = "green", ...gitTarget] = process.argv.slice(2);
assert.ok(interpreter && ["green", "handoff-red", "timing-red", "activation-timeout-red", "retirement-red"].includes(phase), "Pass the pinned brs interpreter");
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
    assert.match(xml, /<Timer id="retirementDeadline" duration="2" repeat="false"/);
    assert.doesNotMatch(script, /\bSetFocus\s*\(/i);
  }
  if (phase === "handoff-red") {
    // Mantiene la lógica anterior; sólo permite entregar eventos que aún no observaba.
    script += "\nsub OnLibraryActivationStatus(event as Object)\nend sub"
      + "\nsub OnLibraryActivationTimeout(event as Object)\nend sub\n";
  }
  // Simula una notificación entregada al asignar la URI, antes de continuar Init.
  const uriAssignment = /^([ \t]*m\.libraryLoader\.uri = "pkg:\/lib\/xupertv-lib\.zip")$/m;
  assert.match(script, uriAssignment);
  script = script.replace(uriAssignment, '$1\n    FixtureAfterLibraryUri()');
  const exerciseDeadlineRace = ["green", "activation-timeout-red", "retirement-red"].includes(phase);
  if (exerciseDeadlineRace) {
    // La expiración durante start no debe activar un hijo ya desprendido.
    const start = /^([ \t]*m\.activationDeadline\.control = "start")$/m;
    assert.match(script, start);
    script = script.replace(start, '$1\n    FixtureAfterActivationStart()');
  }
  const exerciseRetirement = ["green", "retirement-red"].includes(phase);
  const hasRetirementCallbacks = /^sub OnLibraryRetirementStatus\(/m.test(script);
  if (!hasRetirementCallbacks) script += "\nsub OnLibraryRetirementStatus(event as Object)\nend sub\nsub OnLibraryRetirementTimeout(event as Object)\nend sub\n";
  script += "\nfunction IncludeRetirementCallbacks() as Boolean\nreturn " + hasRetirementCallbacks + "\nend function\n";
  script += "\nfunction IncludeActivationDeadlineRace() as Boolean\nreturn " +
    exerciseDeadlineRace + "\nend function\n" +
    "function IncludeRetirementCases() as Boolean\nreturn " + exerciseRetirement + "\nend function\n";
  const program = join(work, "bootstrap.brs");
  const fixture = readFileSync(new URL("tests/roku/EmbeddedLibraryBootstrapFixture.brs", root), "utf8");
  writeFileSync(program, [script, fixture].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", work, program], {
    encoding: "utf8", timeout: 10000,
  });
  assert.ifError(result.error);
  if (phase === "timing-red") {
    assert.match(result.stderr, /invalid|non-iterable/i);
    console.log(result.stderr.trim());
  } else {
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    const lines = result.stdout.trim().split(/\r?\n/);
    const marks = lines.filter(line => !line.startsWith("[XPR_BOOTSTRAP] "));
    const cases = ["ready", "invalid-child", "refused", "wrong-type", "missing-ack", "timeout",
      "failure", "observer", "timer", "no-loader", "foreign-loader", "foreign-timer", "async-ack",
      "foreign-root", "ack-observer", "request-rejected", "activation-timer", "sync-ready", "global-unavailable"];
    if (exerciseDeadlineRace) cases.push("activation-expiry-before-request");
    const normal = ["activation", "retired", "detach", "message", "code"];
    const expected = cases.flatMap(name => {
      if (["observer", "timer", "no-loader", "global-unavailable"].includes(name)) {
        return [name, ...["detach", "message", "code"].map(s => name + "-" + s)];
      }
      const waits = ["async-ack", "foreign-root", "sync-ready", "wrong-type", "missing-ack"].includes(name);
      const owns = ["foreign-loader", "foreign-timer", "async-ack", "foreign-root", "sync-ready"].includes(name);
      return [name + "-local", ...(waits ? [name + "-waiting"] : []),
        ...(owns ? [name + "-owner"] : []), name, ...normal.map(s => name + "-" + s),
        ...(exerciseRetirement && ["ready", "missing-ack", "wrong-type", "activation-expiry-before-request"].includes(name) ? [name + "-revocation"] : [])];
    });
    const retirementLabels = ["retire-async-waiting", "retire-async-foreign", "retire-async-confirmed", "retire-async-duplicate",
      "retire-timeout-waiting", "retire-timeout-foreign", "retire-timeout-foreign-timer", "retire-timeout-unconfirmed", "retire-timeout-late"];
    if (exerciseRetirement) expected.push(...retirementLabels);
    assert.deepEqual(marks.map(line => line.replace(/^(PASS|FAIL) /, "")), expected);
    if (phase === "handoff-red") {
      for (const name of ["ready", "async-ack-waiting", "foreign-root-owner", "wrong-type-waiting", "ack-observer-code"]) {
        assert.ok(marks.includes("FAIL " + name), name);
      }
    } else {
      const expectedFailure = "activation-expiry-before-request-activation";
      assert.deepEqual(marks, expected.map(label =>
        ((phase === "activation-timeout-red" && label === expectedFailure) ||
          (phase === "retirement-red" && ["missing-ack-revocation", "wrong-type-revocation", ...retirementLabels.filter(name => name !== "retire-async-duplicate")].includes(label)) ? "FAIL " : "PASS ") + label));
      const diagnostics = lines.filter(line => line.startsWith("[XPR_BOOTSTRAP] "));
      const codes = ["000", "005", "006", "007", "007", "004", "003", "002", "001", "002",
        "000", "000", "000", "000", "008", "008", "008", "000", "009"];
      if (exerciseDeadlineRace) codes.push("007");
      if (exerciseRetirement) codes.push("007", "007");
      assert.equal(diagnostics.length, codes.length, "Exactly one terminal diagnostic per scenario");
      diagnostics.forEach((line, index) => {
        assert.match(line, new RegExp("^\\[XPR_BOOTSTRAP\\] code=BOOT-" + codes[index]
          + " load=(none|loading|ready|failed|unknown)$"));
      });
      assert.equal(diagnostics[5], "[XPR_BOOTSTRAP] code=BOOT-004 load=loading");
    }
    console.log(marks.join("\n"));
  }
} finally {
  rmSync(work, { recursive: true, force: true });
}
