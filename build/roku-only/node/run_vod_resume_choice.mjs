import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
const module=(readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")+"\n"+readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8"));
const routine=module.match(/^function ResolveExplicitVodResume\([^\n]*\n[\s\S]*?^end function/m)?.[0];
assert.ok(routine,"Missing explicit resume contract");
const integer=module.match(/^function IsWatchInteger\([^\n]*\n[\s\S]*?^end function/m)?.[0];
if (routine.includes("IsWatchInteger(")) assert.ok(integer,"Missing integer validation contract");
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const homeRoutines=["StartVodDetailPlayback","IsHomeShelf","OfferVodResumeChoice","OnVodResumeChoice","RetireVodDetailWarning"].map(name=>{
  const method=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
  assert.ok(method,name);
  return method.replace('CreateObject("roSGNode", "StandardMessageDialog")',"FakeResumeDialog()");
});
const start=home.match(/^sub StartVodPlayback\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(start,"Missing actual playback publication");
const series=start.indexOf("m.player.vodSeriesContentId =");
const request=start.indexOf("m.player.vodRetryRequest =");
const content=start.indexOf("m.player.vodContentId =");
assert.ok(series >= 0 && series < request && request < content, "Publish identity and explicit request before content notification");
const playerXml=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.xml"),"utf8");
assert.match(playerXml,/<field id="vodContentId"\s+type="string" alwaysNotify="true"\s*\/>/);
const player=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
assert.match(player,/m\.top\.ObserveField\("vodContentId", "OnVodContentSet"\)/);
const preference = home.includes("VodResumePreference()") ? readFileSync(join(source,"source/VodResumePreference.brs"),"utf8").replaceAll('CreateObject("roRegistrySection", "xuper_prefs")',"FakeResumePreferenceRegistry()") : "";
const temp=mkdtempSync(join(tmpdir(),"xpr-resume-choice-"));
try {
  const file=join(temp,"probe.brs");
  writeFileSync(file,[...(integer?[integer]:[]),routine,...homeRoutines,preference,...["VodResumeChoiceFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  const checks = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(checks.length,27);
  assert.deepEqual(checks.filter(row=>row[1] === "FAIL").map(row=>JSON.parse(row[2]).label), phase === "red" ? [
    "Preferred start is presented first without starting",
    "Opened dialogue retains the meaning of its selected index",
    "Explicit start never sends a resume request"
  ] : []);
} finally {rmSync(temp,{recursive:true,force:true});}
