/** Contrasta propiedad de errores de renovación sin transporte ni Portal. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [brs, source, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "red"].includes(phase));
const app = readFileSync(source, "utf8");
const [callback] = [...app.matchAll(/^sub OnRenewError\([^\n]*\)[\s\S]*?^end sub/gim)];
assert.ok(callback, "Missing production renewal callback");
const fixtureRoot = new URL("../../tests/roku/", import.meta.url);
const work = mkdtempSync(join(tmpdir(), "xpr-renewal-error-"));
try {
  writeFileSync(join(work, "manifest"), "title=Renewal callback probe\nmajor_version=1\n");
  const script = join(work, "probe.brs");
  writeFileSync(script, [callback[0],
    'function SafeStr(value as Dynamic) as String\n    return value.ToStr()\nend function',
    ...["RenewalErrorOwnerFixture.brs", "check_value.brs"].map(
      (name) => readFileSync(new URL(name, fixtureRoot), "utf8")),
  ].join("\n"));
  const entry = resolve(brs);
  const scriptEntry = /\.[cm]?js$/i.test(entry);
  const args = ["-r", work, script];
  const result = spawnSync(scriptEntry ? process.execPath : entry,
    scriptEntry ? [entry, ...args] : args, { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map((row) => row[1]);
  console.log(result.stdout.trim());
  assert.deepEqual(observed, phase === "green" ? Array(8).fill("PASS") :
    ["FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "PASS", "PASS", "FAIL"]);
  assert.equal(result.stdout.trim().split("\n").at(-1), phase === "green" ? "FAILURES= 0" : "FAILURES= 6");
} finally {
  rmSync(work, { recursive: true, force: true });
}
