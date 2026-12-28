import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { compilerArgs, flags, validatePolicy, validateProjectConfig, verifyLock } from "./compile_sources.mjs";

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
