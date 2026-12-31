import {sceneMember} from "./scene_source_locator.mjs";
import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica el contrato real de la limpieza selectiva y la presentación. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync,existsSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase]=process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const cachePath=join(source,"components/HomeScreen/TemporaryCatalogCache.brs");
if(phase==="red") assert.ok(existsSync(cachePath),"No existe un dueño de limpieza selectiva");
const cache=readFileSync(cachePath,"utf8");
const settings=readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const xml=readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
const scene=readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
assert.match(xml,/id="opt13" text="Limpiar caché temporal"/);
assert.match(scene,/CallFunc\("ClearTemporaryCatalogCache", scope\)/);
assert.match(settings,/else if action = "temporaryCache"/);
const parts=[cache,...["TakeTemporaryCacheRequest","ShowTemporaryCacheResult","OnConfirmChoice","CloseConfirm","HighlightSettings"].map(name=>{
 const match=settings.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\)[\\s\\S]*?^end \\1`,"m")); assert.ok(match,name); return match[0];
})];
const lab=mkdtempSync(join(tmpdir(),"xpr-temporary-cache-"));
try{
 const entry=join(lab,"Probe.brs");
 writeFileSync(entry,[...parts,...["TemporaryCacheActionFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",lab,entry],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error); assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(24).fill("PASS"));
}finally{rmSync(lab,{recursive:true,force:true});}
