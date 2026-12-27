/** Prueba propiedad de cierre y restauración de foco sin dispositivo. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["red", "green", "reset-red", "reset-green"].includes(phase));
const reset = phase.startsWith("reset-");
const callback = reset ? "OnPinResetFire" : "OnErrorDlgClosed";
const matches = [...readFileSync(source, "utf8").matchAll(
  new RegExp("^sub " + callback + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "gm"))];
assert.equal(matches.length, 1);
const tests = new URL("../../../tests/roku/", import.meta.url);
const lab = mkdtempSync(join(tmpdir(), "xpr-pin-error-focus-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Dialog focus probe\nmajor_version=1\n");
  const script = join(lab, "probe.brs");
  writeFileSync(script, [matches[0][0], ...["PinErrorFocusFixture.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL(name, tests), "utf8")
      .replace("m.failures = 0", "m.failures = 0\n    m.runPinReset = " + reset))].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", lab, script], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  console.log(run.stdout.trim());
  const observed = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((item) => item[1]);
  const expected = {
    red: ["FAIL", "FAIL", "FAIL", "PASS", "PASS", "FAIL"],
    green: Array(6).fill("PASS"),
    "reset-red": ["FAIL", "FAIL", "FAIL", "FAIL", "PASS", "PASS", "PASS", "FAIL"],
    "reset-green": Array(8).fill("PASS"),
  }[phase];
  assert.deepEqual(observed, expected);
  assert.equal(run.stdout.trim().split("\n").at(-1),
    "FAILURES= " + expected.filter((item) => item === "FAIL").length);
} finally {
  rmSync(lab, { recursive: true, force: true });
}
