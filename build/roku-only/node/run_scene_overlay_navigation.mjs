import {sceneMember} from "./scene_source_locator.mjs";
/** Ejecuta la navegación de MainScene con dobles de nodos y eventos. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(["red", "green", "reset-red", "reset-green", "settings-green"].includes(phase));
const read = (path) => readFileSync(join(source, path), "utf8");
const name = "SceneOverlayNavigation.brs";
const scene = readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
const xml = readFileSync(sceneMember(source,"MainScene.xml"),"utf8");
const routine = (code, symbol) => {
  const match = code.match(new RegExp("^(function|sub) " + symbol + "\\([^\\n]*\\n[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, symbol);
  return match[0];
};
const symbols = ["OnShowSettings", "OnSettingsAction", "OnShowDebug", "OnDebugAction", "CloseDebug"];
if (scene.includes("sub RetireOwnedPlaybackContext(")) symbols.push("RetireOwnedPlaybackContext");
const bodies = symbols.map((symbol) => routine(scene, symbol));
if (xml.includes("pkg:/source/" + name) || xml.includes("pkg:/components/MainScene/" + name)) {
  bodies.push(readFileSync(sceneMember(source,name),"utf8"));
  assert.doesNotMatch(scene, /m\.(settingsScreen|debugScreen)\.SetFocus\(true\)/);
}
bodies.push(routine(read("source/ChannelUtilities.brs"), "SafeStr"));
const sandbox = mkdtempSync(join(tmpdir(), "xpr-overlay-navigation-"));
try {
  writeFileSync(join(sandbox, "manifest"), "title=Overlay navigation test\nmajor_version=1\n");
  const file = join(sandbox, "Scene.brs");
  writeFileSync(file, [
    ...bodies,
    "function CheckSettingsOverlayRail() as Boolean\nreturn "+(phase==="settings-green")+"\nend function",
    "function CheckTechnicalResetFailure() as Boolean\nreturn "+phase.startsWith("reset-")+"\nend function",
    ...["SceneOverlayNavigationTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")),
  ].join("\n"));
  const run = runDirectedBrs(brs, ["-r", sandbox, file], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const results = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  assert.equal(results.length, phase==="settings-green"?5:phase.startsWith("reset-")?26:21);
  const failed = results.filter(([status]) => status === "FAIL").map(([, label]) => label);
  const expected = phase === "reset-red"?[
    "Rejected technical reset keeps the owning Debug visible",
    "Rejected technical reset does not start Setup",
    "Rejected technical reset requests a fixed local notice",
    "Another explicitly confirmed successful reset may enter Setup",
  ]:phase === "red" ? [
    "Settings owns overlay while competing Debug signal is consumed",
    "Duplicate open does not refocus Settings",
    "Foreign action cannot clear Home history",
    "Foreign action cannot close Settings",
    "Retired Settings close cannot revive hidden Home",
    "Retired Settings action cannot touch Home favorites",
    "Setup-owned navigation suppresses Settings",
    "Debug owns overlay while competing Settings signal is consumed",
    "Foreign Debug renew cannot retire Debug or renew session",
    "Retired Debug wipe cannot reset account",
    "Retired Debug close cannot reenter Home",
  ] : [];
  assert.deepEqual(failed, expected);
  assert.match(run.stdout, new RegExp("FAILURES= " + expected.length + "\\s*$"));
} finally {
  rmSync(sandbox, { recursive: true, force: true });
}
