import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta evidencia de variante en código productivo; la sonda y transporte son sintéticos. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const root = new URL("../../../", import.meta.url);
function extract(path, name) {
  const source = readFileSync(rokuHarnessURL(path, root), "utf8");
  const match = source.match(new RegExp("^function " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end function", "m"));
  assert.ok(match, name);
  return match[0];
}
const capabilities = "roku:/source/HardwareCapabilities.brs";
const lab = mkdtempSync(join(tmpdir(), "xpr-codec-variant-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Variant codec evidence\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [
    extract("roku:/components/HomeScreen/CodecProbeTask/CodecProbeTask.brs", "ProbeSingleItem"),
    extract("roku:/source/ChannelUtilities.brs", "SafeStr"),
    extract("roku:/source/PortalValueFormatting.brs", "CoerceInteger"),
    extract(capabilities, "Hardware_CodecLabel"),
    extract(capabilities, "Hardware_CodecFromMetadata"),
    extract(capabilities, "Hardware_CodecSupported"),
    extract(capabilities, "Hardware_DescribeDeclaredMedia"),
    ...["CodecVariantShapeTests.brs", "check_value.brs"].map(
      (name) => readFileSync(new URL("tests/roku/" + name, root), "utf8")),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  if (phase === "red") {
    assert.match(result.stderr, /Attempting to iterate across values of non-iterable type Integer/);
    assert.doesNotMatch(result.stdout, /FAILURES=|^(PASS|FAIL) /m);
    console.log("RED malformed variant group: non-iterable Integer; no assertions completed");
  } else {
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.equal(outcomes.length, 1);
  assert.equal(outcomes.filter((mark) => mark === "FAIL").length, 0);
  assert.match(result.stdout, /FAILURES= 0\s*$/);
  }
} finally {
  rmSync(lab, {recursive: true, force: true});
}
