/** Verifica separación de datos visuales y límites geométricos de Ajustes. */
import assert from "node:assert/strict";
import {readFileSync,mkdtempSync,writeFileSync,rmSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {settingsMember} from "./settings_source_locator.mjs";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs]=process.argv.slice(2);
const xml=readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
const tag=id=>{const t=xml.match(new RegExp('<[^>]*id="'+id+'"[^>]*>'));assert.ok(t,id);return t[0];};
const attr=(t,key)=>t.match(new RegExp(key+'="([^"]+)"'))?.[1];
const box=id=>{const t=tag(id),[x,y]=JSON.parse(attr(t,"translation"));return {x,y,right:x+Number(attr(t,"width")),bottom:y+Number(attr(t,"height"))};};
for(let i=0;i<8;i++){
 const a=box("categoryIcon"+i),b=box("category"+i),r=box("categoryBg"+i);
 assert.ok(a.x>=r.x&&a.right<=b.x&&a.y>=r.y&&a.bottom<=r.bottom);
 const uri=attr(tag("categoryIcon"+i),"uri");
 assert.ok(uri.startsWith("pkg:/images/"));
 readFileSync(join(source,uri.slice(5)));
}
for(let i=0;i<14;i++){
 const row=box("optBg"+i),line=box("optDivider"+i);
 assert.ok(line.x>=row.x&&line.right<=row.right&&line.y>=row.y&&line.bottom<=row.bottom);
 if(i<4||i===13) continue;
 const name=box("optTitle"+i),value=box("optValue"+i);
 assert.ok(name.x>=row.x&&name.right<=value.x&&value.right<=row.right&&name.y===row.y&&value.y===row.y&&name.bottom===row.bottom&&value.bottom===row.bottom);
 assert.equal(attr(tag("opt"+i),"opacity"),"0");
}
const helper=readFileSync(settingsMember(source,"SettingsOptionNavigation.brs"),"utf8");
const code=readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const routines=["OnSettingsPreferenceText","PresentSettingsPreferenceRow"].map(name=>code.match(new RegExp("^sub "+name+"\\([^\\n]*\\)[\\s\\S]*?^end sub","m"))?.[0]);
assert.ok(routines.every(Boolean));
const fixture=readFileSync(new URL("../../../tests/roku/SettingsVisualFixture.brs",import.meta.url),"utf8");
const dir=mkdtempSync(join(tmpdir(),"xpr-settings-visual-"));
try{
 const path=join(dir,"Probe.brs");
 writeFileSync(path,helper+"\n"+routines.join("\n")+"\n"+fixture+"\n"+readFileSync(new URL("../../../tests/roku/check_value.brs",import.meta.url),"utf8"));
 const run=runDirectedBrs(brs,["-r",dir,path],{encoding:"utf8",timeout:15000});
 assert.ifError(run.error);assert.equal(run.status,0,run.stderr);assert.equal(run.stderr,"");process.stdout.write(run.stdout);
 assert.equal(run.stdout.match(/^PASS /gm)?.length,10);assert.doesNotMatch(run.stdout,/^FAIL /m);
}finally{rmSync(dir,{recursive:true,force:true});}
