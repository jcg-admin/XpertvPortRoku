/** Ejecuta propiedad y liberación del proxy con un nodo de prueba sin red. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "red-duplicate", "green-source-switch", "green", "pair-red", "pair-green", "ready-error-red", "ready-error-green"].includes(phase));
const transport = readFileSync(join(source, "components/VideoPlayer/hls/LiveManifestTransport.brs"), "utf8");
const tests = new URL("../../../tests/roku/", import.meta.url);
const temp = mkdtempSync(join(tmpdir(), "xpr-manifest-proxy-retirement-"));
try {
  const file = join(temp, "Probe.brs");
  const fixtures = ["ManifestProxyRetirementTests.brs", "check_value.brs"].map(name =>
    readFileSync(new URL(name, tests), "utf8"));
  const interrupted = phase === "green-source-switch";
  const pair = phase.startsWith("pair-");
  const readyError = phase.startsWith("ready-error-");
  writeFileSync(file, [`function CheckReadyAfterError() as Boolean\nreturn ${readyError}\nend function`,`function CheckColdHeaderPair() as Boolean\nreturn ${pair}\nend function`, `function CheckInterruptedSourceSwitch() as Boolean\nreturn ${interrupted}\nend function`, transport.replace(/createObject\("roSGNode", "ManifestProxy"\)/i, "CreateProxyFixture()"), ...fixtures].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", temp, file], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const rows = [...run.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  const expected = Array(10).fill("PASS");
  if (phase === "red") expected[0] = expected[1] = expected[5] = "FAIL";
  if (phase === "red-duplicate") expected[5] = "FAIL";
  if (interrupted) expected.push(...Array(4).fill("PASS"));
  if (pair) expected.push(phase === "pair-red" ? "FAIL" : "PASS", "PASS");
  if (readyError) expected.push(phase === "ready-error-red" ? "FAIL" : "PASS", phase === "ready-error-red" ? "FAIL" : "PASS", "PASS");
  assert.deepEqual(rows, expected);
} finally {
  rmSync(temp, {recursive:true, force:true});
}
