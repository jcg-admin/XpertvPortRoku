/** Recorrido de búsqueda a reproducción y relectura de registros sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
import {searchCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import {addVodDetailOwnerFixture} from "./vod_detail_owner_fixture.mjs";

const [source,brs,mode="green"]=process.argv.slice(2);
assert.ok(["green","red","boundary-green","boundary-red"].includes(mode));
const read=path=>readFileSync(join(source,path),"utf8");
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
function routine(body,name) {
  const matches=[...body.matchAll(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b","gm"))];
  assert.equal(matches.length,1,name);return matches[0][0];
}
const boundary=mode.startsWith("boundary-");
const home=read("components/HomeScreen/HomeScreen.brs");
const search=read("components/HomeScreen/SearchCatalog.brs");
const extract=(body,names)=>names.map(name=>routine(body,name));
const history=extract(home,["HistoryItems","HistoryAdd","ReadRawHistoryRows","HasValidCatalogIdentity","ConfirmedHistoryStorageMatches","RestoreConfirmedHistoryStorage"]).join("\n");
const resumeModule="components/HomeScreen/VodResumeSeason.brs";
const resume=existsSync(join(source,resumeModule)) ? [read(resumeModule)] :
 extract(home,["RetireVodResumeSeasonRequest","RetireVodResumeSeason","VodResumeSeasonCurrent",
 "StartVodResumeSeason","ResumeVodSeasonNumber","BuildVodResumeSeasonSnapshot",
 "OnVodResumeSeasonResponse","OnVodResumeSeasonError"]);
const parts=[
 ...resume,
 restrictionShape(read("source/ProtocolAndParentalControls.brs"),home),
 ...extract(home,["OpenVodDetail","IsSeries","VodContentVersion","ApplyVodDetailData","ApplyVodSeasonData","BuildVodSeasons","EpisodeSeasonKey","OnVodDetailResp","OnVodDetailError","TakeVodDetailTask","RetireVodDetailTask","StartVodDetailRequest","HasPlayableEpisodeId","HandleVodDetailKey","OpenVodEpisodeDetail","ReturnToVodSeriesDetail","StartVodDetailPlayback","CloseVodDetail","IsLocked","EnterVodSeasonEpisodes","CancelVodSeasonRequest","FinishVodSeasonResponse","IsAvailableVodSeasonRow","LogVodDetailTrace","RememberVodEpisodeFocus","RestoreVodEpisodeFocus","Select_","OpenItem","ApplyVodFilter","ItemCode","IsVodSection","IsLiveSection","BuildVodEpisodeNavigation","ResolveVodEpisodeNavigationTarget","ApplyVodEpisodeNavigation","StartResolvedVodEpisode","StartVodPlayback"]),
 ...extract(search,["RunSearch","RetireSearchTask","LoadSearchPage","TakeOwnedSearchTask","OnSearchResp","ResolveSearchPageAdmission","AppendSearchRows","FinishSearchPageFailure","SearchRowKey","MergeSearchPageRows","RequestMoreSearchResults"]),
 read("source/VodSeasonPresentation.brs"),read("components/HomeScreen/VodMetadataCache.brs"),
 ...extract(read("source/PortalService/PortalSessionState.brs"),["CurrentPortalCatalogContext"]),
 ...extract(read("source/WatchPersistence/WatchPersistenceContext.brs"),["IsWatchScope","WatchContextId"]),
 ...extract(read("source/VodMetadataPresentation.brs"),["VodRawValue","VodTextValue","ChooseVodSynopsis","VodSynopsisText"]),
 ...extract(read("source/ChannelUtilities.brs"),["SafeStr"]),
 ...extract(read("source/VodCatalogPageData.brs"),["IsMergeableVodRow","MergeVodPageRows"]),
 read("components/HomeScreen/HistoryDescriptor.brs"),read("source/CatalogSelection.brs"),
 history.replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"JourneyRegistry()"),
 read("source/WatchPersistence/WatchProgressStore.brs").replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"JourneyRegistry()"),
 read("components/VideoPlayer/vod/VodWatchProgress.brs").replace('CreateObject("roDateTime").AsSeconds()',"JourneyClock()"),
 ...extract(fixture("VodSeasonIdsFixture.brs"),["SameTask","ObserveTask","UnobserveTask","Api_OpTask","Sender","ReadPayload","Reply","Api_ParseOp","Tern","FirstImageUrl","RenderVodDetail","RetireVodDetailWarning","RetireVodDetailProbe","ProbeDetailItemCodec","SetFocus","Children","RemoveChildren","v4a21","v4a21_activeKv","v4a25","CurrentWatchScope","IsHomeShelf","RetireVodDetailPoster"]),
 fixture("SearchDetailCompositeSupport.brs").split("sub CheckSearchDetailComposite()")[0],
 fixture("EpisodicPersistenceJourneyFixture.brs"),fixture("check_value.brs"),
 `function IncludeBoundaryJourney() as Boolean\nreturn ${boundary}\nend function`,
];
if(boundary){
 const fixtureIndex=parts.findIndex(p=>p.includes("sub ArrangeRenderer()"));
 assert.ok(fixtureIndex>=0);
 for(const name of ["StartVodEpisodeSeasonRequest","RetireVodEpisodeSeasonRequest"]){
   parts[fixtureIndex]=parts[fixtureIndex].replace(routine(parts[fixtureIndex],name),"");
 }
 const owners=extract(home,["StartVodEpisodeSeasonRequest","RetireVodEpisodeSeasonRequest","OnVodEpisodeSeasonResponse","FinishVodEpisodeSeasonRequest"])
   .map(body=>body.replace('CreateObject("roSGNode", "StandardMessageDialog")',"JourneySeasonDialog()"));
 parts.push(...owners);
}
parts.push(...catalogRowContextSupport(source,parts),...searchCatalogContextFunctions(source,parts));
if(mode==="red" || mode==="boundary-red"){
 const idx=parts.findIndex(p=>p.startsWith("sub StartResolvedVodEpisode("));
 assert.ok(idx>=0);
 const original=parts[idx];
 parts[idx]=original.replace('if not automatic then m.player.CallFunc("CommitVodReturnProgress", request.contentId, request.seriesId)',
   mode==="boundary-red" ? 'if not automatic and request.pending <> true then m.player.CallFunc("CommitVodReturnProgress", request.contentId, request.seriesId)' :
   "' Mutación privada: omitir confirmación anterior.");
 assert.notEqual(parts[idx],original);
}
const root=mkdtempSync(join(tmpdir(),"xpr-episodic-journey-"));
try{
 const script=join(root,"Probe.brs");
 writeFileSync(script,parts.join("\n"));addVodDetailOwnerFixture(script);
 const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:boundary ? 15000 : 20000});
 process.stdout.write(result.stdout);assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 const failed=[...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label);
 if(mode==="red") assert.deepEqual(failed,["Previous episode return persists last confirmed position"]);
 else if(mode==="boundary-red") assert.deepEqual(failed,["Boundary transition persists confirmed predecessor progress"]);
 else assert.deepEqual(failed,[]);
 assert.equal([...result.stdout.matchAll(/^(PASS|FAIL) /gm)].length,boundary ? 24 : 16);
}finally{rmSync(root,{recursive:true,force:true});}
