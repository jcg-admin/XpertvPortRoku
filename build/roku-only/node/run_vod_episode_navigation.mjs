import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,readFileSync,writeFileSync,mkdtempSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["auto-immediate","green","near-end-red","near-end-green","episode-modal-red","episode-modal-green","provider-season-red","resume-season-red","resume-status-red","resume-boundary-red"].includes(phase));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const resumePath = join(source,"components/HomeScreen/VodResumeSeason.brs");
const resumeModule = existsSync(resumePath) ? readFileSync(resumePath,"utf8") : "";
const resume = (resumeModule || home).includes("sub StartVodResumeSeason(");
const combined = home+"\n"+resumeModule;
if (resumeModule) assert.match(readFileSync(join(source,"components/HomeScreen/HomeScreen.xml"),"utf8"),/pkg:\/components\/HomeScreen\/VodResumeSeason\.brs/);
const code=[...(resumeModule ? ["VodResumePacketOwned","SettleVodResumeLoading",...(resumeModule.includes("function ResumeVodSeasonDirectory(") ? ["ResumeVodSeasonDirectory"] : [])] : []),...(resume ? ["RetireVodResumeSeasonRequest","RetireVodResumeSeason","VodResumeSeasonCurrent","StartVodResumeSeason","ResumeVodSeasonNumber","BuildVodResumeSeasonSnapshot","OnVodResumeSeasonResponse","OnVodResumeSeasonError"] : []),"BuildVodEpisodeNavigation","OnVodEpisodeAction","OnPlayerState","ApplyVodEpisodeNavigation",...(home.includes("function StartVodEpisodeSeasonRequest(") ? ["StartResolvedVodEpisode","StartVodEpisodeSeasonRequest","RetireVodEpisodeSeasonRequest","OnVodEpisodeSeasonCancel","OnVodEpisodeSeasonResponse","OnVodEpisodeSeasonError","FinishVodEpisodeSeasonRequest"] : []),...(home.includes("function OfferVodNextEpisode(") ? ["OfferVodNextEpisode","ResolveVodEpisodeNavigationTarget","RetireVodDetailWarning"] : []),...(home.includes("sub OnVodNextEpisodeTimer(") ? ["ArmVodNextEpisodeTimer","RetireVodNextEpisodeTimer","OnVodNextEpisodeTimer","FinishVodNextEpisodeChoice","VodNextEpisodeCountdownText"] : [])].map(name=>{
  const match=combined.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0].replace('CreateObject("roSGNode", "StandardMessageDialog")', "FakeNextDialog()").replace('CreateObject("roSGNode", "Timer")', "FakeNextTimer()");
});
if(home.includes("VodNearEndWasCancelled(")) code.push(readFileSync(join(source,"components/HomeScreen/HomeVodNearEndNotice.brs"),"utf8"));
const portal=readFileSync(join(source,"source/PortalService/PortalSessionState.brs"),"utf8");
code.push(portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m)[0]);
code.push(`function CheckSeasonDecodeOwner() as Boolean\nreturn ${phase==="green"}\nend function`, `function CheckRejectedAutomaticBoundary() as Boolean\nreturn ${phase==="green"}\nend function`, `function IncludeResumeBoundary() as Boolean\nreturn ${phase==="green" || phase==="resume-boundary-red"}\nend function`,
  `function IncludeResumeSeasonCases() as Boolean\nreturn ${phase==="green" || phase==="resume-season-red" || phase==="resume-status-red"}\nend function`,
  `function IncludeResumeSeasonHydration() as Boolean\nreturn ${(phase==="green" || phase==="resume-status-red") && resume}\nend function`,
  `function IncludeProviderSeasonCases() as Boolean\nreturn ${phase==="green" || phase==="provider-season-red" || phase==="resume-status-red"}\nend function`,
  `function IncludeEpisodeModalCases() as Boolean\nreturn ${phase.startsWith("episode-modal-")}\nend function`,
  `function CheckNearEndCancel() as Boolean\nreturn ${phase.startsWith("near-end-")}\nend function`,
  `function CheckNearEndHome() as Boolean\nreturn ${phase==="near-end-green"}\nend function`);
if (phase === "green") {
  const portalApi = readFileSync(join(source,"components/PortalService/PortalApi.brs"),"utf8");
  for (const symbol of ["Api_ParseOp","Api_PortalSignalOwner","Api_ReadReturnCode"]) {
    const block = portalApi.match(new RegExp("^function "+symbol+"\\([^\\n]*\\)[\\s\\S]*?^end function","m"))?.[0];
    assert.ok(block,symbol);
    if (symbol === "Api_ParseOp") {
      assert.equal(block.split("owner.sessionStale = true").length,2);
      code.push(block.replace("function Api_ParseOp(","function ParseSeasonSignal(").replace("owner.sessionStale = true","PublishSeasonSignal(owner)"));
    } else code.push(block);
  }
}
const watch=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
code.push(watch.match(/^function WatchContextId\([^\n]*\)[\s\S]*?^end function/m)[0]);
const dir=mkdtempSync(join(tmpdir(),"xpr-episode-navigation-"));
try {
  // Los recorridos que comparten objeto y acciones consecutivas permanecen
  // juntos; los escenarios con inicialización independiente tienen su plazo.
  const expected=phase==="auto-immediate"?33:phase==="episode-modal-green"?72:phase==="near-end-green"?81:phase==="green"?140:phase==="resume-boundary-red"?93:phase==="resume-status-red"?117:phase==="provider-season-red"?85:84;
  const groups=phase==="auto-immediate" ? [["player",expected]] : phase==="green"
    ? [["season",38],["player",33],["resume",39],["boundary",30]]
    : [["all",expected]];
  let output="";
  for(const [group,count] of groups) {
    const program=join(dir,"probe.brs");
    writeFileSync(program,[...code,`function EpisodeFixtureGroup() as String\nreturn "${group}"\nend function`,
      readFileSync(join(source,"source/VodSeasonPresentation.brs"),"utf8"),
      ...["VodEpisodeNavigationFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
    addLivePreviewOwnerFixture(program);
    const result=runDirectedBrs(brs,["-r",dir,program],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    assert.equal(result.stdout.match(/^PASS /gm)?.length,count);
    output+=result.stdout;
  }
  assert.equal(output.match(/^PASS /gm)?.length,expected);
  if(phase==="provider-season-red") assert.equal(output.match(/^FAIL /gm)?.length,6);
  else if(phase==="episode-modal-red") assert.equal(output.match(/^FAIL /gm)?.length,4);
  else if(phase==="resume-boundary-red") assert.equal(output.match(/^FAIL /gm)?.length,13);
  else if(phase==="resume-status-red") assert.equal(output.match(/^FAIL /gm)?.length,6);
  else if(phase==="resume-season-red") assert.equal(output.match(/^FAIL /gm)?.length,1);
  else if(phase==="near-end-red") assert.equal(output.match(/^FAIL /gm)?.length,1);
  else assert.doesNotMatch(output,/^FAIL /m);
} finally {rmSync(dir,{recursive:true,force:true});}
