import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { bootstrapEntry, checkBootstrapMembers, compilerArgs, flags, validatePolicy, validateProjectConfig, verifyLock } from "./compile_sources.mjs";

const policy = JSON.parse(readFileSync(new URL("compile-profile.json", import.meta.url), "utf8"));
const locked = readFileSync(new URL("../toolchain/bsc/package-lock.json", import.meta.url));

test("Validation cannot opt into packaging, staging, deployment or plugins", () => {
  validatePolicy(policy);
  for (const key of ["createPackage", "copyToStaging", "deploy", "plugins", "extends", "host"]) {
    assert.throws(() => validatePolicy({ ...policy, [key]: true }), /disabled/);
  }
});

test("Compiler flags explicitly ignore other projects and do not write outputs", () => {
  assert.deepEqual(compilerArgs("/isolated/bsconfig.json"), [
    "--project", "/isolated/bsconfig.json", "--create-package=false", "--copy-to-staging=false", "--deploy=false",
    "--diagnostic-level=warn", "--noColor",
  ]);
});

test("CLI cannot accept a deploy or additional compiler switch", () => {
  assert.throws(() => flags(["--toolchain", ".", "--deploy"]), /Unknown option/);
  assert.throws(() => flags([]), /locked BSC/);
  assert.equal(flags(["--toolchain", ".", "--source", "test-app"]).source, "test-app");
});

test("BrighterScript lock must match byte for byte", () => {
  assert.equal(verifyLock(locked, Buffer.from(locked)), "0.73.9");
  assert.throws(() => verifyLock(locked, Buffer.concat([locked, Buffer.from("\n")])), /differs/);
});

test("Independent compilation requires an exact revision and excludes composed input", () => {
  const revision = "1".repeat(40);
  assert.equal(flags(["--toolchain", ".", "--independent-revision", revision]).revision, revision);
  assert.throws(() => flags(["--toolchain", ".", "--independent-revision", "HEAD"]), /exact Git commit/);
  assert.throws(() => flags(["--toolchain", ".", "--source", "runtime",
    "--independent-revision", revision]), /separate/);
});

test("Tracked project config permits no side effects or external inputs", () => {
  const safe = { rootDir: "src", createPackage: false, copyToStaging: false, deploy: false };
  validateProjectConfig(JSON.stringify(safe));
  for (const override of [
    { rootDir: "../borrowed" }, { createPackage: true }, { copyToStaging: true },
    { deploy: true }, { plugins: [] }, { extends: "other.json" }, { files: [] }, { outFile: "x.zip" },
  ]) {
    assert.throws(() => validateProjectConfig(JSON.stringify({ ...safe, ...override })),
      /source-only Roku project config/);
  }
});

test("Tracked project config rejects ambiguous duplicate settings", () => {
  const duplicate = '{"rootDir":"other","rootDir":"src","createPackage":false,'
    + '"copyToStaging":false,"deploy":false}';
  assert.throws(() => validateProjectConfig(duplicate), /source-only Roku project config/);
});

test("Bootstrap validation selects exactly one commit and no other input mode", () => {
  const revision = "1".repeat(40);
  assert.equal(flags(["--toolchain", ".", "--bootstrap-revision", revision]).bootstrapRevision, revision);
  for (const args of [["--bootstrap-revision", "HEAD"],
    ["--bootstrap-revision", revision, "--source", "channel"],
    ["--bootstrap-revision", revision, "--independent-revision", revision],
    ["--bootstrap-revision", revision, "--scene", "Other"]]) {
    assert.throws(() => flags(["--toolchain", ".", ...args]));
  }
});

test("Bootstrap entry changes only one canonical scene creation site", () => {
  const legacy = 'sub Main()\r\n    scene = screen.CreateScene("MainScene")\r\nend sub\r\n';
  assert.equal(bootstrapEntry(Buffer.from(legacy)).toString(), legacy.replace('"MainScene"', '"BootstrapScene"'));
  for (const source of [legacy + legacy, legacy.replace('"MainScene"', '"Other"'),
    legacy.replace("scene =", "other ="), legacy + "' CreateScene\n"]) {
    assert.throws(() => bootstrapEntry(Buffer.from(source)), /exact legacy/);
  }
});

test("Bootstrap source rejects extra projects, artifacts and missing files", () => {
  const root = "src/components/BootstrapScene/BootstrapScene";
  const members = ["bsconfig.json", "src/manifest", "src/source/Main.brs", root + ".brs", root + ".xml",
    "src/images/icon_focus_hd.png", "src/images/icon_side_hd.png", "src/images/splash_fhd.jpg",
    "src/images/splash_hd.jpg"];
  checkBootstrapMembers([...members, "src/NOTICE.txt"]);
  for (const other of ["src/lib/xupertv-lib.zip", "src/components/MainScene.xml", "src/source/Other.brs"]) {
    assert.throws(() => checkBootstrapMembers([...members, other]), /exact bootstrap/);
  }
  assert.throws(() => checkBootstrapMembers(members.slice(1)), /exact bootstrap/);
  assert.throws(() => checkBootstrapMembers([...members.slice(1), members[1]]), /exact bootstrap/);
});

test("Library-only compile rejects ambiguous source selection", () => {
  const revision = "1".repeat(40);
  assert.equal(flags(["--toolchain", ".", "--library-revision", revision]).libraryRevision, revision);
  for (const extra of ["--bootstrap-revision", "--independent-revision", "--source"]) {
    assert.throws(() => flags(["--toolchain", ".", "--library-revision", revision, extra, revision]),
      /its own exact Git input/);
  }
  assert.throws(() => flags(["--toolchain", ".", "--library-revision", "HEAD"]), /exact Git commit/);
});

test("Explicit bootstrap identity accepts one canonical entry without changing bytes", () => {
  const revision = "1".repeat(40);
  const mode = "--bootstrap-entry-identity";
  assert.equal(flags(["--toolchain", ".", "--bootstrap-revision", revision, mode]).bootstrapIdentity, true);
  assert.throws(() => flags(["--toolchain", ".", mode]), /requires.*bootstrap-revision/);
  const entry = Buffer.from('sub Main()\r\n    scene = screen.CreateScene("BootstrapScene")\r\nend sub\r\n');
  assert.deepEqual(bootstrapEntry(entry, true), entry);
  for (const other of [entry.toString().replace("BootstrapScene", "MainScene"),
    entry.toString() + entry.toString(), "' CreateScene\n" + entry.toString(),
    entry.toString().replace("    scene", "'    scene")]) {
    assert.throws(() => bootstrapEntry(Buffer.from(other), true), /exact canonical/);
  }
  assert.throws(() => bootstrapEntry(entry), /exact legacy/);
});
