import {settingsMember} from "./settings_source_locator.mjs";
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
assert.match(read("LoadingIndicator/LoadingIndicator.brs"),
  /poster\.ObserveField\("loadStatus", "OnSpinnerArtworkReady"\)/,
  "Artwork callback is wired to the native BusySpinner poster");
const settings = readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
const setup = read("SetupScreen.xml");
const setupSpinner = setup.match(/<LoadingIndicator id="setupSpinner"[^>]*>/)?.[0];
assert.ok(setupSpinner, "Setup uses shared sized LoadingIndicator");
assert.match(setupSpinner, /control="stop"/);
const attr = (tag, name) => tag.match(new RegExp(name+'="([^"]+)"'))?.[1];
const spinner = [...JSON.parse(attr(setupSpinner, "translation")), Number(attr(setupSpinner, "spinnerSize"))];
const centerWidth = Number(attr(setupSpinner, "centerWidth") ?? 0);
const centerHeight = Number(attr(setupSpinner, "centerHeight") ?? 0);
if (centerWidth > 0 && centerHeight > 0) {
  spinner[2] = Math.min(spinner[2], centerWidth, centerHeight);
  spinner[0] += (centerWidth - spinner[2]) / 2;
  spinner[1] += (centerHeight - spinner[2]) / 2;
}
const panel = setup.match(/<Rectangle id="setupPanel"[^>]*>/)?.[0];
const hint = setup.match(/<Label id="setupHint"[\s\S]*?>/)?.[0];
const cancel = setup.match(/<Label id="setupCancel"[\s\S]*?>/)?.[0];
assert.ok(panel && hint && cancel);
const box = tag => [...JSON.parse(attr(tag,"translation")), Number(attr(tag,"width")), Number(attr(tag,"height"))];
const bounds = box(panel), status = box(hint), cancellation = box(cancel);
for (const scale of [1, 2/3]) {
  assert.equal((spinner[0]+spinner[2]/2)*scale, (bounds[0]+bounds[2]/2)*scale, "Setup spinner centered in panel");
  assert.ok(spinner[1] >= bounds[1] && spinner[1]+spinner[2] <= status[1] &&
    status[1]+status[3] <= cancellation[1] && cancellation[1]+cancellation[3] <= bounds[1]+bounds[3],
    "Setup spinner, status and cancel bands do not overlap");
  for (const rect of [status,cancellation])
    assert.equal((rect[0]+rect[2]/2)*scale, 960*scale, "Setup text centered");
}
for (const [background, frame, total] of [["categoryBg", "categoryFrame", 8], ["optBg", "optFrame", 11]]) {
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
    extract(read("FocusFrame/FocusFrame.brs"), "UpdateFocusFrame"),
    extract(read("LoadingIndicator/LoadingIndicator.brs"), "OnSpinnerSizeChanged"),
    // La ausencia del callback en RED se representa por un observador inerte.
    read("LoadingIndicator/LoadingIndicator.brs").includes("sub OnSpinnerArtworkReady(") ?
      extract(read("LoadingIndicator/LoadingIndicator.brs"), "OnSpinnerArtworkReady") :
      "sub OnSpinnerArtworkReady()\nend sub",
    extract(read("SetupScreen.brs"), "OnSetupBusyChanged"),
    ...["SharedVisualWidgetFixture.brs", "check_value.brs"].map(name =>
      readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))
  ].join("\n"));
  const result = runDirectedBrs(brs, ["-r", temp, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length, 26);
  assert.match(result.stdout, /FAILURES= 0/);
} finally { rmSync(temp, {recursive: true, force: true}); }
