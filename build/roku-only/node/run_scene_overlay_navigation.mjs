/** Ejecuta la navegación de MainScene con dobles de nodos y eventos. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
const read = (path) => readFileSync(join(source, path), "utf8");
const name = "SceneOverlayNavigation.brs";
const scene = read("components/MainScene.brs");
const xml = read("components/MainScene.xml");
const routine = (code, symbol) => {
  const match = code.match(new RegExp("^(function|sub) " + symbol + "\\([^\\n]*\\n[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, symbol);
  return match[0];
};
const bodies = ["OnShowSettings", "OnSettingsAction", "OnShowDebug"].map((symbol) => routine(scene, symbol));
if (xml.includes("pkg:/source/" + name)) {
  bodies.push(read("source/" + name));
  assert.doesNotMatch(scene, /m\.(settingsScreen|debugScreen)\.SetFocus\(true\)/);
}
bodies.push(routine(read("source/ChannelUtilities.brs"), "SafeStr"));
const sandbox = mkdtempSync(join(tmpdir(), "xpr-overlay-navigation-"));
try {
  writeFileSync(join(sandbox, "manifest"), "title=Overlay navigation test\nmajor_version=1\n");
  const file = join(sandbox, "Scene.brs");
  writeFileSync(file, [
    ...bodies,
    ...["SceneOverlayNavigationTests.brs", "check_value.brs"].map((path) =>
      readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8")),
  ].join("\n"));
  const run = spawnSync(resolve(brs), ["-r", sandbox, file], { encoding: "utf8", timeout: 15000 });
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  assert.equal(run.stdout.match(/^PASS /gm)?.length, 9);
  assert.match(run.stdout, /FAILURES= 0\s*$/);
} finally {
  rmSync(sandbox, { recursive: true, force: true });
}
