import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const util=readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8");
function routine(body,name) {
  const match=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
}
const code=["OnPlayerState","SavePendingLive","IsLiveSection","ReadLastLiveRows","ProjectLastLiveRecord","LastLiveRegistryMatches","RestoreLastLiveRegistry","LiveStableId"].map(name=>routine(home,name)
  .replace('CreateObject("roRegistrySection", "jglcustoms")',"FakeLiveRegistry()"));
code.push(routine(util,"SafeStr"),routine(util,"IsValidStr"));
const scope=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
code.push(routine(scope,"IsWatchScope"),routine(scope,"WatchContextId"));
const work=mkdtempSync(join(tmpdir(),"xpr-live-last-owner-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[...code,`function IncludeDirectLiveOwner() as Boolean\nreturn ${phase.startsWith("direct-")}\nend function`,`function IncludeConfirmedHistory() as Boolean\nreturn ${phase.startsWith("history-")}\nend function`,...["LiveLastChannelOwnerFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(script);
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),phase==="direct-red"?[...Array(10).fill("PASS"),...Array(5).fill("FAIL")]:phase==="history-red"?[...Array(11).fill("PASS"),"FAIL","FAIL"]:Array(phase==="direct-green"?17:phase==="history-green"?13:10).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
