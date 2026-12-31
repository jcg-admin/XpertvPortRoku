import {sceneMember} from "./scene_source_locator.mjs";
/** Comprueba el punto de entrada y la escena embebida sin activar Portal. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve, relative } from "node:path";
import { bootstrapEntry } from "../../roku/compile_sources.mjs";

const [root, proof, revision, interpreter, phase = "green"] = process.argv.slice(2);
assert.ok(root && proof && /^[0-9a-f]{40}$/.test(revision) && interpreter && ["red", "green", "allocation-red", "bootstrap", "bootstrap-identity", "flat-replay"].includes(phase));
const receipt = JSON.parse(readFileSync(proof, "utf8"));
assert.equal(receipt.source_revision, revision);
assert.deepEqual(receipt.source_roots, ["xupertv-app/src", "xupertv-lib/src"]);
assert.equal(receipt.source_profile, phase === "flat-replay" ? "development-flat-replay" : "development");
if (phase === "flat-replay") {
  const projection = receipt.entry_projection;
  assert.equal(projection?.tracked_scene, "BootstrapScene");
  assert.equal(projection.staged_scene, "MainScene");
  assert.equal(projection.staged_sha256, receipt.files["source/Main.brs"]);
  assert.notEqual(projection.tracked_sha256, projection.staged_sha256);
}
assert.equal(receipt.network, false);
assert.equal(receipt.package_generated, false);
assert.equal(receipt.native, "NOT_RUN");
const verified = name => {
  const bytes = readFileSync(join(root, name));
  assert.equal(createHash("sha256").update(bytes).digest("hex"), receipt.files[name], name);
  return bytes.toString("utf8");
};
const manifest = verified("manifest");
const isBootstrap = phase === "bootstrap" || phase === "bootstrap-identity";
const scenePath = isBootstrap ? "components/BootstrapScene/BootstrapScene.xml" : relative(root,sceneMember(root,"MainScene.xml")).replaceAll("\\","/");
const scene = verified(scenePath);
const declarations = [...scene.matchAll(/<component\s+[^>]*\bname=["']([A-Za-z][A-Za-z0-9_]*)["'][^>]*>/g)];
assert.equal(declarations.length, 1, "Expected exactly one embedded Scene declaration");
assert.match(declarations[0][0], /\bextends=["']Scene["']/);
const embedded = declarations[0][1];
let main = verified("source/Main.brs");
if (isBootstrap) {
  assert.equal(embedded, "BootstrapScene");
  main = bootstrapEntry(Buffer.from(main), phase === "bootstrap-identity").toString("utf8");
}
for (const [original, replacement] of [
  ["sub Main()", "sub RunAppEntry()"],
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
  const abort = phase === "red" ? "FAIL" : "PASS";
  for (const [label, name, failCreation, expected, allocation = ""] of [
    ["embedded", embedded, false, ["PASS", "PASS", "PASS", "PASS"]],
    ["mismatched_scene", "SyntheticMismatchedScene", false, ["FAIL", abort, abort, ...(isBootstrap ? ["PASS"] : [])]],
    ["invalid_scene", embedded, true, ["PASS", abort, abort, ...(isBootstrap ? ["PASS"] : [])]],
    ["invalid_screen", embedded, false, ["PASS"], "screen"],
    ["invalid_port", embedded, false, [phase === "allocation-red" ? "FAIL" : "PASS"], "port"],
  ]) {
    if (phase === "red" && allocation) continue;
    const declarations = [
      `function EmbeddedSceneName() as String\nreturn "${name}"\nend function`,
      `function FixtureRejectScene() as Boolean\nreturn ${failCreation}\nend function`,
      `function ExpectNoBootstrapFallback() as Boolean\nreturn ${isBootstrap}\nend function`,
      `function FixtureFailedAllocation() as String\nreturn "${allocation}"\nend function`,
    ];
    writeFileSync(program, [main, ...fixtures, ...declarations].join("\n"));
    const result = spawnSync(resolve(interpreter), ["-r", temp, program], { encoding: "utf8", timeout: 10000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    if (phase === "allocation-red" && allocation === "screen") {
      assert.match(result.stderr, /setMessagePort.*is not a function and cannot be called/);
      assert.doesNotMatch(result.stdout, /^PASS /m);
      process.stderr.write(result.stderr);
      console.log("SUMMARY invalid_screen expected interpreter error before guard");
      continue;
    }
    assert.equal(result.stderr, "");
    const marks = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m => m[1]);
    assert.deepEqual(marks, expected, result.stdout);
    process.stdout.write(result.stdout);
    console.log(`SUMMARY ${label} ${marks.filter(mark => mark === "PASS").length} PASS ${marks.filter(mark => mark === "FAIL").length} FAIL`);
  }
} finally {
  rmSync(temp, { recursive: true, force: true });
}
