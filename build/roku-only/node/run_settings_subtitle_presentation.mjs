import {settingsMember} from "./settings_source_locator.mjs";
/** Ejecuta la acción productiva para presentación de subtítulos externos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source, brs] = process.argv.slice(2);
const code = readFileSync(settingsMember(source,"SettingsScreen.brs"), "utf8");
const sections = ["ActivateSubtitlePresentationSetting", "UpdateSubtitlePresentationLabels", "SettingsSubtitleSizeName", "SettingsSubtitleOffsetText"].map(name => {
  const match=code.match(new RegExp("^(sub|function) "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
});
const temp=mkdtempSync(join(tmpdir(),"xpr-settings-subtitle-presentation-"));
try {
  const program=join(temp,"Probe.brs");
  writeFileSync(program, [...sections,
    ...["SettingsSubtitlePresentationFixture.brs", "check_value.brs"].map(name =>
      readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,program],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout.trim());
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,15);
  assert.match(result.stdout,/FAILURES= 0/);
} finally {rmSync(temp,{recursive:true,force:true});}
