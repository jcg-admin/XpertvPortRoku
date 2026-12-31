import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica el ajuste productivo de acción inicial al retomar y su persistencia. */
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
const pref = read("source/VodResumePreference.brs").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")',"FakeScreenRegistry()");
const xml = readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
assert.match(xml, /id="opt12"/);
assert.match(xml, /uri="pkg:\/source\/VodResumePreference.brs"/);
assert.match(read("components/HomeScreen/HomeScreen.xml"), /uri="pkg:\/source\/VodResumePreference.brs"/);
const dir = mkdtempSync(join(tmpdir(),"xpr-vod-resume-pref-"));
try {
  const path = join(dir,"probe.brs");
  const registryDouble = fixture("SettingsScreenPreferenceFixture.brs").split("sub Main()")[0];
  writeFileSync(path,[pref,routine("ActivateVodResumeSetting"),routine("SettingsVodResumeLabel"), registryDouble, fixture("VodResumePreferenceFixture.brs"),fixture("check_value.brs")].join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,path],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout.trim());
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,13);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(dir,{recursive:true,force:true});}
