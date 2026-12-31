import {sceneMember} from "./scene_source_locator.mjs";
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs]=process.argv.slice(2);
const path=join(source,"source/WatchPersistence/WatchPersistenceContext.brs");
const context=existsSync(path)?readFileSync(path,"utf8").replace(/^function WatchScopeDigest\([^\n]*\n[\s\S]*?^end function/m,""):`
function BuildVerifiedWatchScope(data as Object,provider as String) as Dynamic
 return invalid
end function
function WatchScopePair(provider as Dynamic,account as Dynamic) as Dynamic
 return provider+account
end function`;
const pairs=["fixture-a","fixture-b"].map(account=>{const pair="watch-v1:8:provider"+account.length+":"+account;return `if pair = "${pair}" then return "v1:${createHash("sha256").update(pair).digest("hex")}"`;});
const fakeDigest=`function WatchScopeDigest(pair as String) as Dynamic
${pairs.join("\n")}
return invalid
end function`;
const body=(readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")+"\n"+readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8")).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()");
if (existsSync(path)) {
  const scene=readFileSync(sceneMember(source,"MainScene.brs"),"utf8");
  const player=readFileSync(join(source,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
  assert.match(scene,/nextWatchScope = BuildVerifiedWatchScope\(data, portalCode\)/);
  assert.match(scene,/watchScope:\s*nextWatchScope/);
  assert.match(player,/m\.vodWatchAttemptScope = CurrentWatchScope\(\)/);
  for (const xml of ["MainScene.xml","LibraryRoot.xml","HomeScreen/HomeScreen.xml","VideoPlayer/VideoPlayer.xml"])
    assert.match(readFileSync(xml==="MainScene.xml" ? sceneMember(source,xml) : join(source,"components",xml),"utf8"),/pkg:\/source\/WatchPersistence\/WatchPersistenceContext\.brs/);
}
const work=mkdtempSync(join(tmpdir(),"xpr-watch-scope-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[context,fakeDigest,body,...["VodWatchScopeFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(15).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
