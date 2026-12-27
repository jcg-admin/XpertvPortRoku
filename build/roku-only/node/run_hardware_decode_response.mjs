/** Ejecuta la frontera de capacidad con respuestas sintéticas del SDK. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const contents = readFileSync(join(source, "source/HardwareCapabilities.brs"), "utf8");
const match = contents.match(/^function Hardware_Decode\([^\n]*\n[\s\S]*?^end function\r?$/mi);
assert.ok(match, "Hardware_Decode");
const tests = new URL("../../../tests/roku/", import.meta.url);
const temp = mkdtempSync(join(tmpdir(), "xpr-hardware-response-"));
try {
  const program = join(temp, "Probe.brs");
  const fixtures = ["HardwareDecodeResponseTests.brs", "check_value.brs"].map(name =>
    readFileSync(new URL(name, tests), "utf8"));
  writeFileSync(program, [match[0], ...fixtures].join("\n"));
  const entry = resolve(brs);
  const args = ["-r", temp, program];
  const scriptEntry = /\.m?js$/i.test(entry);
  const result = spawnSync(scriptEntry ? process.execPath : entry,
    scriptEntry ? [entry, ...args] : args, {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(rows, phase === "red"
    ? ["PASS", "PASS", "PASS", "PASS", "FAIL", "FAIL", "PASS", "PASS", "PASS", "PASS"] : Array(10).fill("PASS"));
} finally {
  rmSync(temp, {recursive:true, force:true});
}
