/** Verifica geometría y adaptación de los widgets compartidos con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source, brs] = process.argv.slice(2);
const read = path => readFileSync(join(source, "components", path), "utf8");
function extract(code, name) {
  const value = code.match(new RegExp("^sub " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end sub", "m"));
  assert.ok(value, name);
  return value[0];
}
const settings = read("SettingsScreen.xml");
for (const [background, frame, total] of [["categoryBg", "categoryFrame", 8], ["optBg", "optFrame", 10]]) {
  for (let i = 0; i < total; i++) {
    const bg = settings.match(new RegExp(`<Rectangle id="${background}${i}" translation="([^"]+)" width="(\\d+)" height="(\\d+)"`));
    const focus = settings.match(new RegExp(`<FocusFrame id="${frame}${i}" translation="([^"]+)" frameWidth="(\\d+)" frameHeight="(\\d+)" visible="false"`));
    assert.ok(bg && focus);
    assert.deepEqual(focus.slice(1), bg.slice(1), `Frame bounds ${frame}${i}`);
  }
}
const playAction = [4,6].map(i => {
  const match = settings.match(new RegExp(`<Rectangle id="optBg${i}" translation="(\\[[^"]+\\])" width="(\\d+)" height="(\\d+)"`));
  assert.ok(match);
  return [JSON.parse(match[1])[1], Number(match[3])];
});
assert.ok(playAction[0][0] + playAction[0][1] < playAction[1][0]);
assert.ok(180 + playAction[1][0] + playAction[1][1] < 786, "Playback actions overlap common status");
const audioActions = [5,7,8,9].map(i => {
  const match = settings.match(new RegExp(`<Rectangle id="optBg${i}" translation="(\\[[^"]+\\])" width="(\\d+)" height="(\\d+)"`));
  assert.ok(match);
  return [JSON.parse(match[1])[1], Number(match[3])];
});
for (let i=1; i<audioActions.length; i++) {
  assert.ok(audioActions[i-1][0] + audioActions[i-1][1] < audioActions[i][0]);
}
assert.ok(180 + audioActions.at(-1)[0] + audioActions.at(-1)[1] < 786,
  "External subtitle actions overlap common status");
const temp = mkdtempSync(join(tmpdir(), "xpr-shared-widget-"));
try {
  const program = join(temp, "Probe.brs");
  writeFileSync(program, [
    extract(read("FocusFrame.brs"), "UpdateFocusFrame"),
    extract(read("LoadingIndicator.brs"), "OnSpinnerSizeChanged"),
    ...["SharedVisualWidgetFixture.brs", "check_value.brs"].map(name =>
      readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))
  ].join("\n"));
  const result = runDirectedBrs(brs, ["-r", temp, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length, 7);
  assert.match(result.stdout, /FAILURES= 0/);
} finally { rmSync(temp, {recursive: true, force: true}); }
