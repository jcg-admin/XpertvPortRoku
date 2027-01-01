import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","context-red","state-red"].includes(phase));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
function routine(name) {
  return home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
}
const required=["HandleRemoteKey","IsHomeShelf","ClosePlayer","CloseVodDetail","HandleVodDetailKey","PlayVodDetail","OnPlayerState"];
const optional=[["TryReturnVodDetailPaused",'function TryReturnVodDetailPaused() as Boolean\nreturn false\nend function'],
 ["OnVodRetainedPauseStatus",'sub OnVodRetainedPauseStatus(event as Object)\nend sub'],
 ["OnVodRetainedPauseTimeout",'sub OnVodRetainedPauseTimeout(event as Object)\nend sub'],
 ["ResumeRetainedVodDetail",'function ResumeRetainedVodDetail() as Boolean\nreturn false\nend function'],
 ["RetireVodRetainedPauseTimer",""],["RetainedVodDetailMatches",""],["RetainedVodContextCurrent",""],["CloseRetiredVodDetail",""]];
if (routine("TryReturnVodDetailPaused")) {
 assert.ok(home.includes('ObserveField("vodRetainedPauseStatus", "OnVodRetainedPauseStatus")'));
 for (const n of ["OpenVodDetail","CloseVodDetail","ReturnToVodSeriesDetail","StartVodPlayback"]) assert.ok(routine(n).includes("if m.vodRetainedDetail <> invalid then ClosePlayer(false)"),n);
}
const work=mkdtempSync(join(tmpdir(),"xpr-retained-detail-"));
try {
 const script=join(work,"Probe.brs");
 const body=[...required.map(routine),...optional.map(([n,f])=>routine(n)??f)].join("\n")
   .replaceAll('CreateObject("roSGNode", "Timer")',"FixtureTimer()");
 writeFileSync(script,[body,`function IncludeRetainedStateOrder() as Boolean\nreturn ${phase!=="context-red"}\nend function`,...["VodRetainedDetailFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(script);
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
 console.log(result.stdout);
 const rows=[...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
 assert.equal(rows.length,phase==="context-red"?27:29);
 assert.deepEqual(rows.filter(([,s])=>s==="FAIL").map(([, ,row])=>JSON.parse(row).label),phase==="context-red"?["Retired pause response also closes the obsolete detail","Retired pending context closes detail before another key","Retired paused context closes detail before navigation","Retired pause timeout does not restore an obsolete detail","Retired explicit resume closes obsolete detail without restart"]:phase==="state-red"?["Player state first after context retirement closes obsolete detail without commit"]:[]);
} finally {rmSync(work,{recursive:true,force:true});}
