import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta el texto productivo de diagnóstico con datos artificiales, sin conexiones. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["red", "ota-red", "green"].includes(phase));
const root = new URL("../../../", import.meta.url);
function getRoutine(path, name) {
  const product = readFileSync(rokuHarnessURL(path, root), "utf8");
  const match = product.match(new RegExp("^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
}
const fill = getRoutine("roku:/components/DebugScreen/DebugScreen.brs", "Fill")
  .replace('CreateObject("roAppInfo")', "FixtureApp()");
const presentation = [];
if (fill.includes("BuildDebugStatusHeader(")) {
  const debugXml = readFileSync(rokuHarnessURL("roku:/components/DebugScreen/DebugScreen.xml", root), "utf8");
  assert.match(debugXml, /uri="pkg:\/source\/DebugStatusPresentation\.brs"/);
  presentation.push(getRoutine("roku:/source/DebugStatusPresentation.brs", "BuildDebugStatusHeader"));
}
const capabilities = "roku:/source/HardwareCapabilities.brs";
const stateLabel = readFileSync(rokuHarnessURL(capabilities, root), "utf8").includes("function HardwareSupportStatusText(")
  ? "HardwareSupportStatusText" : "Hardware_YesNo";
const lab = mkdtempSync(join(tmpdir(), "xpr-debug-privacy-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Debug status privacy\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [fill, ...presentation, getRoutine(capabilities, "Hardware_DetailText"),
    getRoutine(capabilities, stateLabel), getRoutine(capabilities, "Hardware_CodecLabel"),
    ...["DebugScreenPrivacyTests.brs", "check_value.brs"].map(
      (file) => readFileSync(new URL("tests/roku/" + file, root), "utf8"))].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.equal(outcomes.length, 11);
  assert.equal(outcomes.filter((mark) => mark === "FAIL").length, phase === "red" ? 5 : phase === "ota-red" ? 1 : 0);
} finally {
  rmSync(lab, {recursive: true, force: true});
}
