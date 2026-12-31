import {settingsMember, settingsSourceRoot} from "./settings_source_locator.mjs";
/** Ejecuta el callback de Ajustes con nodos y roDeviceInfo sintéticos. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join, resolve} from "node:path";

const [interpreter, file, phase] = process.argv.slice(2);
assert.ok(["red", "green", "characterize", "hevc-red", "hevc-green"].includes(phase));
const code = readFileSync(file, "utf8");
const bodies = [code.match(/^sub OnSettingsShown\([^(\r\n]*\)[\s\S]*?^end sub/m)?.[0]];
if (code.includes("sub ShowConnectionSnapshot(")) {
  bodies.push(code.match(/^sub ShowConnectionSnapshot\([^(\r\n]*\)[\s\S]*?^end sub/m)?.[0]);
}
if (code.includes("BuildSettingsCodecGuidance(")) {
  bodies.push(readFileSync(settingsMember(settingsSourceRoot(file),"SettingsCodecPresentation.brs"), "utf8"));
}
if (code.includes("BuildSettingsConnectionPresentation(")) {
  bodies.push(readFileSync(join(settingsSourceRoot(file), "source/SettingsConnectionPresentation.brs"), "utf8"));
}
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-settings-codec-guidance-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies.map((body) => body.replaceAll('CreateObject("roDeviceInfo")', "FixtureNetwork()")),
    ...["SettingsCodecGuidanceTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkFullPolicy = " + (["characterize", "hevc-red", "hevc-green"].includes(phase)) + "\n    m.checkHevcOnly = " + phase.startsWith("hevc-") + "\n    m.standalone = " + code.includes("guidance.alternativeNote"))),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.deepEqual(outcomes, phase === "red" ? ["FAIL", "FAIL", "PASS"] : phase.startsWith("hevc-") ? [...Array(8).fill("PASS"), phase === "hevc-red" ? "FAIL" : "PASS", "PASS"] : Array(phase === "characterize" ? 8 : 3).fill("PASS"));
} finally {
  rmSync(root, {recursive: true, force: true});
}
