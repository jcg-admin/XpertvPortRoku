import {settingsMember, settingsSourceRoot} from "./settings_source_locator.mjs";
/** Ejecuta el callback de Ajustes con nodos y roDeviceInfo sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {dirname, join} from "node:path";

const [interpreter, file, phase] = process.argv.slice(2);
assert.ok(["red", "green", "characterize", "reopened", "layers-red", "layers-green", "refresh"].includes(phase));
const code = readFileSync(file, "utf8");
const bodies = [code.match(/^sub OnSettingsShown\([^(\r\n]*\)[\s\S]*?^end sub/m)?.[0]];
if (code.includes("sub ShowConnectionSnapshot(")) {
  bodies.push(code.match(/^sub ShowConnectionSnapshot\([^(\r\n]*\)[\s\S]*?^end sub/m)?.[0]);
}
if (code.includes("sub RetireBridgePing(")) {
  bodies.push(code.match(/^sub RetireBridgePing\(\)[\s\S]*?^end sub/m)?.[0]);
}
if (code.includes("BuildSettingsCodecGuidance(")) {
  bodies.push(readFileSync(settingsMember(settingsSourceRoot(file),"SettingsCodecPresentation.brs"), "utf8"));
}
if (code.includes("BuildSettingsConnectionPresentation(")) {
  bodies.push(readFileSync(join(settingsSourceRoot(file), "source/SettingsConnectionPresentation.brs"), "utf8"));
}
if (phase === "refresh") {
  bodies.push(code.match(/^sub ActivateSetting\(\)[\s\S]*?^end sub/m)?.[0]);
}
assert.ok(bodies.every(Boolean));
const root = mkdtempSync(join(tmpdir(), "xpr-settings-connection-"));
try {
  writeFileSync(join(root, "manifest"), "title=Local settings model\nmajor_version=1\n");
  const script = join(root, "Test.brs");
  writeFileSync(script, [
    ...bodies.map((body) => body.replaceAll('CreateObject("roDeviceInfo")', "FixtureNetwork()")),
    ...["SettingsConnectionTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")
        .replace("m.failures = 0", "m.failures = 0\n    m.checkSamples = " + (["characterize", "reopened"].includes(phase)) + "\n    m.checkReopen = " + (phase === "reopened") + "\n    m.checkLayerSeparation = " + phase.startsWith("layers-") + "\n    m.checkRefresh = " + (phase === "refresh") + "\n    m.checkOwnedRuntimeLimits = " + bodies.some(body => /^function SettingsRecentVodCode\(/m.test(body)))),
  ].join("\n"));
  if (phase === "reopened") {
    if (bodies[0].includes("BuildSettingsDevicePresentation(")) {
      assert.match(bodies[0], /device = CreateObject\("roDeviceInfo"\)/);
      assert.match(bodies[0], /ShowConnectionSnapshot\(device\)/);
    } else {
      assert.match(bodies[0], /ShowConnectionSnapshot\(CreateObject\("roDeviceInfo"\)\)/);
    }
    assert.match(bodies[1], /deviceInfo\.GetInternetStatus\(\)/);
    assert.doesNotMatch(bodies.slice(0, 2).join("\n"), /(?:Bridge|roUrlTransfer|roRegistrySection|GetIpAddress)/i);
  }
  const result = runDirectedBrs(interpreter, ["-r", root, script], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((m) => m[1]);
  if (phase.startsWith("layers-")) {
    const observed = phase === "layers-red" ? ["FAIL", "FAIL", "FAIL", "PASS"] : Array(4).fill("PASS");
    assert.deepEqual(outcomes, [...Array(5).fill("PASS"), ...observed]);
    assert.match(result.stdout, phase === "layers-red" ? /FAILURES= 3\s*$/ : /FAILURES= 0\s*$/);
  } else {
    assert.deepEqual(outcomes, Array(phase === "refresh" ? 12 : phase === "reopened" ? 12 : phase === "characterize" ? 7 : 5).fill(phase === "red" ? "FAIL" : "PASS"));
  }
} finally {
  rmSync(root, {recursive: true, force: true});
}
