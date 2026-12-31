/** Verifica navegación de categorías de Ajustes con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [source, brs, phase] = process.argv.slice(2);
const xml = readFileSync(join(source, "components/SettingsScreen.xml"), "utf8");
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

const code = readFileSync(join(source, "components/SettingsScreen.brs"), "utf8");
const names = ["onKeyEvent", "HandleSettingsActionKey", "HighlightSettings"];
const sections = names.map(name => code.match(new RegExp("^(sub|function) "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"))?.[0]).filter(Boolean);
const helper = readFileSync(join(source, "source/SettingsOptionNavigation.brs"), "utf8");
const files = ["SettingsSidebarFixture.brs", "check_value.brs"].map(name => readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"));
const lab = mkdtempSync(join(tmpdir(),"xpr-settings-sidebar-"));
try {
  const script = join(lab,"Test.brs");
  writeFileSync(script,[...sections,helper,...files].join("\n"));
  const result = runDirectedBrs(brs,["-r",lab,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m=>m[1]),Array(40).fill("PASS"));
} finally { rmSync(lab,{recursive:true,force:true}); }
