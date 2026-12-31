import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {readFileSync,writeFileSync,mkdtempSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","near-end-red","near-end-green","episode-modal-red","episode-modal-green","provider-season-red","resume-season-red"].includes(phase));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const resume = home.includes("sub StartVodResumeSeason(");
const code=[...(resume ? ["RetireVodResumeSeasonRequest","RetireVodResumeSeason","VodResumeSeasonCurrent","StartVodResumeSeason","ResumeVodSeasonNumber","BuildVodResumeSeasonSnapshot","OnVodResumeSeasonResponse","OnVodResumeSeasonError"] : []),"BuildVodEpisodeNavigation","OnVodEpisodeAction","OnPlayerState","ApplyVodEpisodeNavigation",...(home.includes("function StartVodEpisodeSeasonRequest(") ? ["StartResolvedVodEpisode","StartVodEpisodeSeasonRequest","RetireVodEpisodeSeasonRequest","OnVodEpisodeSeasonCancel","OnVodEpisodeSeasonResponse","OnVodEpisodeSeasonError","FinishVodEpisodeSeasonRequest"] : []),...(home.includes("function OfferVodNextEpisode(") ? ["OfferVodNextEpisode","ResolveVodEpisodeNavigationTarget","OnVodNextEpisodeChoice","RetireVodDetailWarning"] : []),...(home.includes("sub OnVodNextEpisodeTimer(") ? ["ArmVodNextEpisodeTimer","RetireVodNextEpisodeTimer","OnVodNextEpisodeTimer","FinishVodNextEpisodeChoice","VodNextEpisodeCountdownText"] : [])].map(name=>{
  const match=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0].replace('CreateObject("roSGNode", "StandardMessageDialog")', "FakeNextDialog()").replace('CreateObject("roSGNode", "Timer")', "FakeNextTimer()");
});
if(home.includes("VodNearEndWasCancelled(")) code.push(readFileSync(join(source,"components/HomeScreen/HomeVodNearEndNotice.brs"),"utf8"));
const portal=readFileSync(join(source,"source/PortalService/PortalSessionState.brs"),"utf8");
code.push(portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m)[0]);
code.push(`function IncludeResumeSeasonCases() as Boolean\nreturn ${phase==="green" || phase==="resume-season-red"}\nend function`,
  `function IncludeResumeSeasonHydration() as Boolean\nreturn ${phase==="green" && resume}\nend function`,
  `function IncludeProviderSeasonCases() as Boolean\nreturn ${phase==="green" || phase==="provider-season-red"}\nend function`,
  `function IncludeEpisodeModalCases() as Boolean\nreturn ${phase.startsWith("episode-modal-")}\nend function`,
  `function CheckNearEndCancel() as Boolean\nreturn ${phase.startsWith("near-end-")}\nend function`,
  `function CheckNearEndHome() as Boolean\nreturn ${phase==="near-end-green"}\nend function`);
const watch=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
code.push(watch.match(/^function WatchContextId\([^\n]*\)[\s\S]*?^end function/m)[0]);
const dir=mkdtempSync(join(tmpdir(),"xpr-episode-navigation-"));
try {
  const program=join(dir,"probe.brs");
  writeFileSync(program,[...code,readFileSync(join(source,"source/VodSeasonPresentation.brs"),"utf8"),
    ...["VodEpisodeNavigationFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(program);
  const result=runDirectedBrs(brs,["-r",dir,program],{encoding:"utf8",timeout:15000});
  assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  assert.equal(result.stdout.match(/^PASS /gm)?.length,phase==="episode-modal-green"?88:phase==="near-end-green"?97:phase==="green"?115:phase==="provider-season-red"?85:84);
  if(phase==="provider-season-red") assert.equal(result.stdout.match(/^FAIL /gm)?.length,6);
  else if(phase==="episode-modal-red") assert.equal(result.stdout.match(/^FAIL /gm)?.length,4);
  else if(phase==="resume-season-red") assert.equal(result.stdout.match(/^FAIL /gm)?.length,1);
  else if(phase==="near-end-red") assert.equal(result.stdout.match(/^FAIL /gm)?.length,1);
  else assert.doesNotMatch(result.stdout,/^FAIL /m);
} finally {rmSync(dir,{recursive:true,force:true});}
