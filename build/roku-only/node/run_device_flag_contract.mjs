/** Ejecuta el selector productivo con reportes sintéticos del nodo Video. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, file] = process.argv.slice(2);
const code = readFileSync(file, "utf8");
const namePairs = [
  ["IsOptionalDeviceBackendEnabled", "v4a38"],
  ["ReadDeviceBackendFeatureState", "v4a40"],
];
const names = namePairs.map((pair) => pair.find((name) => code.includes("function " + name + "()")));
assert.ok(names.every(Boolean));
const bodies = names.map((name) => code.match(new RegExp(
    "^function " + name + "\\(\\)[^\\r\\n]*[\\s\\S]*?^end function", "m"))?.[0]);
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-device-flag-contract-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies,
    readFileSync(new URL("../../../tests/roku/DeviceFlagContractTests.brs", import.meta.url), "utf8")
      .replace("FixtureEnabled()", names[0] + "()")
      .replaceAll("FixtureStatus()", names[1] + "()"),
    readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.deepEqual(outcomes, Array(5).fill("PASS"));
} finally {
  rmSync(root, {recursive: true, force: true});
}
