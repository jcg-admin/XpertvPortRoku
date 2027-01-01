import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, name) {
  const code = data.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "mi"))?.[0];
  assert.ok(code, name);
  return code;
}
const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "menu-layer-red","live-navigation-red"].includes(phase));
const here = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const player = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
let fixture = here("TerminalVideoRenewalFixture.brs").split("sub Main()")[0];
fixture = fixture.replace(routine(fixture, "ShowOSD"), "");
const checkMenu = phase === "green" || phase === "menu-layer-red";
const liveNavigation = phase === "green" || phase === "live-navigation-red";
const hasObserver = player.includes("sub OnLiveNavigationAvailable(");
const parts = [
  "function CheckLiveNavigationHints() as Boolean\nreturn " + liveNavigation + "\nend function",
  "function HasLiveNavigationObserver() as Boolean\nreturn " + hasObserver + "\nend function",
  ...(hasObserver ? [routine(player,"OnLiveNavigationAvailable")] : []),
  "function CheckMenuLayer() as Boolean\nreturn " + checkMenu + "\nend function",
  ...["OnVideoState", "ObserveVideoRenderer", "ShowOSD", "RetireOsdTimer", "HideOSD"]
    .map((name) => routine(player, name)),
  fixture, here("VodResumeOsdFixture.brs"), here("../../../tests/roku/check_value.brs"),
];
if (player.includes("RefreshVodControlSurface()")) {
  const controls=readFileSync(join(source,"components/VideoPlayer/VodControlFocus.brs"),"utf8");
  parts.push(...["RefreshVodControlSurface","VodControlEpisodeAction"].map(name=>routine(controls,name)));
  parts.push(routine(readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8"),"SafeStr"));
  parts.push("function CheckEpisodeSurfaceProjection() as Boolean\nreturn true\nend function");
} else parts.push("function CheckEpisodeSurfaceProjection() as Boolean\nreturn false\nend function");
if (player.includes("sub ArmOsdTimer(")) parts.push(routine(player, "ArmOsdTimer").replace('CreateObject("roSGNode", "Timer")', "MakeResumeTimer()"));
const dir = mkdtempSync(join(tmpdir(), "xpr-live-warm-origin-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = ["PASS", phase === "red" ? "FAIL" : "PASS", "PASS"];
  if (checkMenu) expected.push(...(phase === "menu-layer-red" ? ["FAIL","FAIL","FAIL","FAIL","PASS"] : Array(5).fill("PASS")));
  if (liveNavigation) expected.push(...(phase === "live-navigation-red" ? ["FAIL","PASS","FAIL","PASS","FAIL"] : Array(5).fill("PASS")));
  if (player.includes("RefreshVodControlSurface()")) expected.push("PASS","PASS");
  assert.deepEqual(outcomes, expected);
  if (phase === "green") {
    const xml = readFileSync(join(source,"components/VideoPlayer/VideoPlayer.xml"),"utf8");
    assert.match(xml,/<field id="liveNavigationAvailable" type="boolean" value="false" onChange="OnLiveNavigationAvailable"/);
    const group = xml.match(/<Group id="liveNavigationHints" visible="false">[\s\S]*?<\/Group>/)?.[0];
    assert.ok(group);
    assert.match(group,/Arriba\/Abajo: Canal/);
    assert.match(group,/Izquierda: Lista/);
    assert.match(group,/pkg:\/images\/ui\/list\.png/);
    assert.match(xml,/OK: Menú/);
    assert.match(xml,/Atrás: Volver/);
  }
  assert.match(result.stdout, phase === "red" ? /FAILURES= 1\s*$/ : phase === "menu-layer-red" ? /FAILURES= 4\s*$/ : phase === "live-navigation-red" ? /FAILURES= 3\s*$/ : /FAILURES= 0\s*$/);
} finally {
  rmSync(dir, {recursive:true, force:true});
}
