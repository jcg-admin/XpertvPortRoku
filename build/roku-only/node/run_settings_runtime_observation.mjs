import {sceneMember} from "./scene_source_locator.mjs";
import {settingsMember} from "./settings_source_locator.mjs";
/** Comprueba que las observaciones se mantienen separadas y no revelan secretos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase]=process.argv.slice(2);
assert.ok(["red","green","recent-red"].includes(phase));
const code=readFileSync(join(source,"source/SettingsConnectionPresentation.brs"),"utf8");
assert.match(code,/function BuildSettingsRuntimeSnapshot/);
const scene=readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
const settings=readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const xml=readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
assert.match(scene,/CallFunc\("SetRuntimeDiagnostic", observation\)/);
assert.match(settings,/m.top.action = "runtimeDiagnosticRefresh"/);
assert.match(xml,/id="runtimeDiagnostic"/);
const extract=(text,name)=>{const match=text.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\)[\\s\\S]*?^end \\1`,"m")); assert.ok(match,name);return match[0];};
const ownership=readFileSync(sceneMember(source,"SceneOverlayNavigation.brs"),"utf8");
const lab=mkdtempSync(join(tmpdir(),"xpr-runtime-observation-"));
try{
 const entry=join(lab,"Probe.brs");
 writeFileSync(entry,["function CheckRecentLiveDiagnostic() as Boolean\nreturn "+(phase==="green")+"\nend function",code,extract(scene,"OnSettingsAction"),extract(settings,"SetRuntimeDiagnostic"),extract(ownership,"SceneOverlayOwnsAction"),...["SettingsRuntimeObservationFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",lab,entry],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),phase === "recent-red" ? [...Array(18).fill("PASS"),...Array(5).fill("FAIL")] : Array(26).fill("PASS"));
}finally{rmSync(lab,{recursive:true,force:true});}
