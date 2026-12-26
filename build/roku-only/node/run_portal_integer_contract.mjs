/** Ejecuta el selector productivo con reportes sintéticos del nodo Video. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, file] = process.argv.slice(2);
const code = readFileSync(file, "utf8");
const name = code.includes("function CoerceInteger(") ? "CoerceInteger" : "AsInt";
const body = code.match(new RegExp("^function " + name + "\\([^\\n]*\\n[\\s\\S]*?^end function", "m"))?.[0];
assert.ok(body);
const root = mkdtempSync(join(tmpdir(), "xpr-portal-integer-contract-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    body,
    readFileSync(new URL("../../../tests/roku/PortalIntegerContractTests.brs", import.meta.url), "utf8")
      .replaceAll("FixtureCoerce(", name + "("),
    readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.deepEqual(outcomes, Array(6).fill("PASS"));
} finally {
  rmSync(root, {recursive: true, force: true});
}
