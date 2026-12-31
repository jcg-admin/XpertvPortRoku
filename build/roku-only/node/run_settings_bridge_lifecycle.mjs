import {settingsMember, settingsSourceRoot} from "./settings_source_locator.mjs";
/** Ejecuta el callback de Ajustes con nodos y roDeviceInfo sintéticos. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join, resolve} from "node:path";

const [interpreter, file, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const code = readFileSync(file, "utf8");
const names = ["OnSettingsShown", "RetireBridgePing", "OnBridgePingResult", "TestBridgeConnection"];
const bodies = names.map((name) =>
  code.match(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "m"))?.[0]);
bodies.push(code.match(/^function onKeyEvent\([^\r\n]*\)[\s\S]*?^end function/m)?.[0]);
if (code.includes("NextVisibleSettingsOption(")) {
  bodies.push(readFileSync(settingsMember(settingsSourceRoot(file),"SettingsOptionNavigation.brs"), "utf8"));
}
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-settings-bridge-lifecycle-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies.map((body) => body.replaceAll('CreateObject("roSGNode", "BridgeTask")', 'FixtureTask("BridgeTask")')),
    ...["SettingsBridgeLifecycleTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")),
  ].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  assert.equal(outcomes.length, 7);
  assert.equal(outcomes.filter((row) => row === "FAIL").length, phase === "red" ? 4 : 0);
} finally {
  rmSync(root, {recursive: true, force: true});
}
