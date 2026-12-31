import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica persistencia real compartida, ajuste visual y acciones productivas. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync,existsSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs] = process.argv.slice(2);
const read = path => readFileSync(join(source,path),"utf8");
const extract = (code,name) => {
  const match=code.match(new RegExp("^(sub|function) "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name); return match[0];
};
const prefPath=join(source,"source/ScreenModePreference.brs");
assert.ok(existsSync(prefPath),"Screen preference must be shared with player");
const settings=readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const xml=readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
const player=read("components/VideoPlayer/VideoPlayer.brs");
assert.match(xml, /uri="pkg:\/source\/ScreenModePreference.brs"/);
assert.match(read("components/VideoPlayer/VideoPlayer.xml"), /uri="pkg:\/source\/ScreenModePreference.brs"/);
assert.match(player, /m\.top\.ObserveField\("visible", "OnScreenModeVisible"\)/);
const helper=read("source/ScreenModePreference.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")',"FakeScreenRegistry()");
const fixture = readFileSync(new URL("../../../tests/roku/SettingsScreenPreferenceFixture.brs",import.meta.url),"utf8");
const layout=read("components/VideoPlayer/VideoViewportLayout.brs");
const dir=mkdtempSync(join(tmpdir(),"xpr-screen-pref-"));
try {
  const program=join(dir,"probe.brs");
  writeFileSync(program,[helper, extract(settings,"ActivateScreenModeSetting"),extract(settings,"SettingsScreenModeLabel"),
    extract(player,"OnScreenModeVisible"),extract(player,"ApplySubItemChoice"),extract(player,"QuickCycleRow"),extract(layout,"ApplyScreenFormat"),
    fixture,readFileSync(new URL("../../../tests/roku/check_value.brs",import.meta.url),"utf8")].join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,program],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout.trim()); assert.equal(result.stdout.match(/^PASS \{/gm)?.length,19);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(dir,{recursive:true,force:true});}
