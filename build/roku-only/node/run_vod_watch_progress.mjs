import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs,phase = "green"] = process.argv.slice(2);
assert.ok(["green","cadence-red"].includes(phase));
const storePath = "source/WatchPersistence/WatchProgressStore.brs";
const storeSource = readFileSync(join(source,storePath),"utf8");
const playerPath = "components/VideoPlayer/vod/VodWatchProgress.brs";
const homeXml = readFileSync(join(source,"components/HomeScreen/HomeScreen.xml"),"utf8");
const playerXml = readFileSync(join(source,"components/VideoPlayer/VideoPlayer.xml"),"utf8");
assert.ok(homeXml.includes("pkg:/"+storePath));
assert.ok(!homeXml.includes("pkg:/"+playerPath));
assert.ok(playerXml.includes("pkg:/"+storePath) && playerXml.includes("pkg:/"+playerPath));
assert.ok(storeSource.includes("function IsWatchProgressRecord("));
assert.ok(storeSource.includes("function WriteVodWatchRecord("));
assert.ok(!/\bm\./i.test(storeSource), "El almacén no posee el estado del reproductor");

const body = (readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")+"\n"+readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8"))
  .replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeWatchRegistry()")
  .replace('CreateObject("roDateTime").AsSeconds()',"FixtureReturnNow()");
const terminal = body.includes("sub FinalizeVodWatchProgress(");
const adapter = `function HasWatchTerminal() as Boolean
return ${terminal}
end function
sub CompleteFixtureTerminal(state as String, now as Integer)
${terminal ? "FinalizeVodWatchProgress(state,now)" : ""}
end sub
function TakeFixtureCompletion() as Dynamic
${body.includes("function TakeVodCompletedEpisode(") ? "return TakeVodCompletedEpisode()" : "return invalid"}
end function`;
if (terminal) {
  const player = readFileSync(join(source,"components/VideoPlayer/VideoPlayer.brs"),"utf8");
  const state = player.match(/^sub OnVideoState\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
  const stop = player.match(/^sub OnControlChanged\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
  const notice = state.indexOf("FinalizeVodWatchProgress(state,");
  assert.ok(notice > state.indexOf("if not src.IsSameNode(m.video)") &&
    notice > state.indexOf("noticeInfo.playbacknoticeepoch") &&
    notice < state.indexOf('SetVodPlaybackState("PLAYBACK_FINISHED")'));
  assert.ok(stop.indexOf('FinalizeVodWatchProgress("stop",') < stop.indexOf("m.vodGen = m.vodGen + 1"));
}
const root = mkdtempSync(join(tmpdir(),"xpr-watch-progress-"));
try {
  const script = join(root,"probe.brs");
  const scope = readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8").match(/^function IsWatchScope\([^\n]*\n[\s\S]*?^end function/m)?.[0];
  assert.ok(scope);
  writeFileSync(script,[scope,body,adapter,...["VodWatchProgressFixture.brs","check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(outcomes.length, 54);
  const failed = outcomes.filter(([, status]) => status === "FAIL").map(([, , row]) => JSON.parse(row).label);
  assert.deepEqual(failed, phase === "cadence-red" ? [
    "Next title saves confirmed advance within previous cadence",
    "Same episode ID in another season has independent cadence",
    "Replacement private scope has independent cadence",
    "Previous scope keeps its own saved position",
  ] : []);
  assert.match(result.stdout, new RegExp("FAILURES= *" + failed.length + "\\s*$"));
} finally {rmSync(root,{recursive:true,force:true});}
