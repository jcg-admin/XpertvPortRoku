/** Comprueba el punto de entrada y la escena embebida sin activar Portal. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [root, proof, revision, interpreter] = process.argv.slice(2);
assert.ok(root && proof && /^[0-9a-f]{40}$/.test(revision) && interpreter);
const receipt = JSON.parse(readFileSync(proof, "utf8"));
assert.equal(receipt.source_revision, revision);
assert.deepEqual(receipt.source_roots, ["xupertv-app/src", "xupertv-lib/src"]);
assert.equal(receipt.source_profile, "development");
assert.equal(receipt.network, false);
assert.equal(receipt.package_generated, false);
assert.equal(receipt.native, "NOT_RUN");
const verified = name => {
  const bytes = readFileSync(join(root, name));
  assert.equal(createHash("sha256").update(bytes).digest("hex"), receipt.files[name], name);
  return bytes.toString("utf8");
};
const manifest = verified("manifest");
const scene = verified("components/MainScene.xml");
const declarations = [...scene.matchAll(/<component\s+[^>]*\bname=["']([A-Za-z][A-Za-z0-9_]*)["'][^>]*>/g)];
assert.equal(declarations.length, 1, "Expected exactly one embedded Scene declaration");
assert.match(declarations[0][0], /\bextends=["']Scene["']/);
const embedded = declarations[0][1];
let main = verified("source/Main.brs");
for (const [original, replacement] of [
  ['CreateObject("roSGScreen")', "FixtureScreen()"],
  ['CreateObject("roMessagePort")', "FixturePort()"],
  ["wait(0, m.port)", "FixtureWait(0, m.port)"],
  ["type(msg)", "FixtureEventType(msg)"],
]) {
  assert.equal(main.split(original).length, 2, original);
  main = main.replace(original, replacement);
}
const fixtures = ["AppBootstrapFixture.brs", "check_value.brs"].map(name =>
  readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const temp = mkdtempSync(join(tmpdir(), "xpr-app-bootstrap-"));
try {
  const program = join(temp, "probe.brs");
  writeFileSync(join(temp, "manifest"), manifest);
  for (const [label, name, expected] of [
    ["embedded", embedded, ["PASS", "PASS", "PASS", "PASS"]],
    ["mismatched_scene", "SyntheticMismatchedScene", ["PASS", "FAIL", "PASS", "PASS"]],
  ]) {
    writeFileSync(program, [main, ...fixtures, `function EmbeddedSceneName() as String\nreturn "${name}"\nend function`].join("\n"));
    const result = spawnSync(resolve(interpreter), ["-r", temp, program], { encoding: "utf8", timeout: 10000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    const marks = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m => m[1]);
    assert.deepEqual(marks, expected, result.stdout);
    process.stdout.write(result.stdout);
    console.log(`SUMMARY ${label} ${marks.filter(mark => mark === "PASS").length} PASS ${marks.filter(mark => mark === "FAIL").length} FAIL`);
  }
} finally {
  rmSync(temp, { recursive: true, force: true });
}
