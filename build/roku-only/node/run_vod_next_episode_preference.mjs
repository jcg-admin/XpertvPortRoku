import {settingsMember} from "./settings_source_locator.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";

const [source,brs]=process.argv.slice(2);
const preference=readFileSync(join(source,"source/VodNextEpisodePreference.brs"),"utf8")
  .replaceAll('CreateObject("roRegistrySection", "xuper_prefs")',"FakePreferenceRegistry()");
const settings=readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8")
  .match(/^sub ActivateSetting\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(settings);
for(const component of ["SettingsScreen.xml","HomeScreen/HomeScreen.xml"])
  assert.match(readFileSync(component==="SettingsScreen.xml" ? settingsMember(source,component) : join(source,"components",component),"utf8"),/pkg:\/source\/VodNextEpisodePreference\.brs/);
const dir=mkdtempSync(join(tmpdir(),"xpr-next-preference-"));
try {
  const script=join(dir,"probe.brs");
  writeFileSync(script,[preference,settings,...["VodNextEpisodePreferenceFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  assert.equal(result.stdout.match(/^PASS /gm)?.length,14);
  assert.doesNotMatch(result.stdout,/^FAIL /m);
} finally {rmSync(dir,{recursive:true,force:true});}
