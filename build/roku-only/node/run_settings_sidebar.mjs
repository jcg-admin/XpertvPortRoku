import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica navegación de categorías de Ajustes con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [source, brs, phase] = process.argv.slice(2);
const xml = readFileSync(settingsMember(source,"SettingsScreen.xml"), "utf8");
const attr = (tag, key) => tag.match(new RegExp(key + '="([^"]+)"'))?.[1];
const bounds = tag => {
  const [x,y] = JSON.parse(attr(tag,"translation"));
  const width = Number(attr(tag,"width") ?? attr(tag,"frameWidth"));
  const height = Number(attr(tag,"height") ?? attr(tag,"frameHeight"));
  assert.ok(Number.isFinite(width) && Number.isFinite(height) && width > 0 && height > 0);
  return {x,y,right:x+width,bottom:y+height};
};
const status = bounds(xml.match(/<Label[^>]*id="status"[^>]*>/)[0]);
const footer = bounds(xml.match(/<Label text="↑\/↓ Categoría o acción[^>]*>/)[0]);
const panels = [...xml.matchAll(/(<Group id="categoryPanel\d+"[^>]*>)([\s\S]*?)<\/Group>/g)];
assert.equal(panels.length,8);
let contentClear = true;
for (const [,group,children] of panels) {
  const [x,y] = JSON.parse(attr(group,"translation"));
  const nodes = [...children.matchAll(/<(?:Label|Rectangle|FocusFrame)\s[^>]*>/g)];
  assert.ok(nodes.length >= 2);
  for (const [tag] of nodes) {
    const node = bounds(tag);
    if (x+node.right > status.x && x+node.x < status.right &&
        y+node.bottom > status.y && y+node.y < status.bottom) contentClear = false;
  }
}
assert.equal(contentClear,phase !== "geometry-red", "Status must not overlap category content");
assert.ok(status.bottom <= footer.y, "Status must not overlap the footer");
console.log("Settings geometry: " + (contentClear ? "PASS" : "RED reproduced"));
const inTitleSafe = rectangle => rectangle.x >= 96 && rectangle.right <= 1824
  && rectangle.y >= 54 && rectangle.bottom <= 1026
  && rectangle.x * 2/3 >= 64 && rectangle.right * 2/3 <= 1216
  && rectangle.y * 2/3 >= 36 && rectangle.bottom * 2/3 <= 684;
const nodeById = id => {
  const match = xml.match(new RegExp(`<[^>]*id="${id}"[^>]*>`));
  assert.ok(match,id);
  return bounds(match[0]);
};
const safeFailures = [];
if (phase !== "geometry-red" && phase !== "return-focus-red") {
  const background=xml.match(/<Rectangle[^>]*color="0x081321FF"[^>]*\/>/)[0];
  const viewport=bounds(attr(background,"translation") ? background : background.replace("<Rectangle","<Rectangle translation=\"[0,0]\""));
  assert.deepEqual(viewport,{x:300,y:0,right:1920,bottom:1080},"Settings must not cover the existing main rail");
  const playbackRows=[12,4,11,6].map(id=>nodeById("opt"+id));
  const playbackReport=nodeById("avcMark");
  for (let i=1;i<playbackRows.length;i++) assert.ok(playbackRows[i-1].bottom<=playbackRows[i].y,"Playback controls follow the visible focus order");
  assert.ok(playbackRows[3].bottom<=playbackReport.y,"Saved preferences precede playback capability report");
  for (const [,group,children] of panels) {
    const [x,y]=JSON.parse(attr(group,"translation"));
    for (const [tag] of children.matchAll(/<(?:Label|Rectangle|FocusFrame)\s[^>]*>/g)) {
      const rect=bounds(tag);
      assert.ok(x+rect.x>=300 && x+rect.right<=1824 && y+rect.bottom<=1026,"Settings controls fit the available content viewport");
    }
  }
}
for (let i=0; i<8; ++i) {
  const frame = nodeById(`categoryFrame${i}`);
  const bg = nodeById(`categoryBg${i}`);
  const label = nodeById(`category${i}`);
  assert.deepEqual(frame,bg,`Category ${i} focus must align with the background`);
  assert.ok(label.x >= frame.x+16 && label.right <= frame.right-16,
    `Category ${i} label must stay padded within its selected row`);
  if (!inTitleSafe(frame) || !inTitleSafe(label)) safeFailures.push(`category ${i}`);
}
const version = nodeById("appVersion");
if (!inTitleSafe(footer)) safeFailures.push("footer");
if (!inTitleSafe(version)) safeFailures.push("version");
assert.ok(footer.right <= version.x,"Footer must remain separate from the version");
assert.deepEqual(safeFailures,[],"FHD/HD title-safe controls");

const code = readFileSync(settingsMember(source,"SettingsScreen.brs"), "utf8");
const names = ["onKeyEvent", "HandleSettingsActionKey", "HighlightSettings"];
const sections = names.map(name => code.match(new RegExp("^(sub|function) "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"))?.[0]).filter(Boolean);
const helper = readFileSync(settingsMember(source,"SettingsOptionNavigation.brs"), "utf8");
const files = ["SettingsSidebarFixture.brs", "check_value.brs"].map(name => readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"));
const lab = mkdtempSync(join(tmpdir(),"xpr-settings-sidebar-"));
try {
  const script = join(lab,"Test.brs");
  writeFileSync(script,[...sections,helper,`function IncludeMainRailTests() as Boolean\nreturn ${phase!=="geometry-red"&&phase!=="return-focus-red"}\nend function`,`function IncludePlaybackOrderTests() as Boolean\nreturn ${phase!=="geometry-red"&&phase!=="return-focus-red"}\nend function`,...files].join("\n"));
  const result = runDirectedBrs(brs,["-r",lab,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout.trim());
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m=>m[1]);
  if (phase === "return-focus-red") { assert.equal(outcomes.length,43); assert.equal(outcomes.filter(value=>value === "FAIL").length,2); }
  else assert.deepEqual(outcomes,Array(phase === "geometry-red" ? 43 : 52).fill("PASS"));
} finally { rmSync(lab,{recursive:true,force:true}); }
