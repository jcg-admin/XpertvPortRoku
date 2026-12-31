import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica el ajuste productivo de calidad inicial y su persistencia. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source, brs] = process.argv.slice(2);
const read = path => readFileSync(join(source,path),"utf8");
const fixture = name => readFileSync(new URL("../../../tests/roku/"+name, import.meta.url),"utf8");
const settings = readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const routine = name => {
  const match=settings.match(new RegExp("^(sub|function) "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
};
const pref = read("source/VodQualityPreference.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")',"FakeScreenRegistry()");
const xml = readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
assert.match(xml, /id="opt11"/);
assert.match(xml, /uri="pkg:\/source\/VodQualityPreference.brs"/);
assert.match(read("components/VideoPlayer/VideoPlayer.xml"), /uri="pkg:\/source\/VodQualityPreference.brs"/);
const dir = mkdtempSync(join(tmpdir(),"xpr-vod-quality-"));
try {
  const path = join(dir,"probe.brs");
  const registryDouble = fixture("SettingsScreenPreferenceFixture.brs").split("sub Main()")[0];
  writeFileSync(path,[pref,routine("ActivateVodQualitySetting"),routine("SettingsVodQualityLabel"), registryDouble, fixture("VodQualityPreferenceFixture.brs"),fixture("check_value.brs")].join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,path],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout.trim());
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,15);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(dir,{recursive:true,force:true});}
