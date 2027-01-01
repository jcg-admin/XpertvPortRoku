/** Recorrido compuesto de catálogo, ficha, reproducción y progreso aislado. */
import {mkdirSync,mkdtempSync,writeFileSync,readFileSync,rmSync} from "node:fs";
import {join} from "node:path";
import assert from "node:assert/strict";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(source && brs && ["red","green"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const src="";
const body=read(src+"components/HomeScreen/HomeScreen.brs");
const routine=(b,n)=>b.match(new RegExp("^(sub|function) "+n+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"))[0];
const portal=read(src+"components/PortalService/PortalApi.brs");
const root=mkdtempSync(join(tmpdir(),"xpr-vod-detail-context-"));
try {
 const comp=join(root,"components"),srcDir=join(root,"source");mkdirSync(comp);mkdirSync(srcDir);
 const write=(n,s)=>writeFileSync(join(comp,n),s);
 const xml=read(src+"components/CatalogScreen/CatalogScreen.xml").replace(/  <script[^\n]*\n/g,"").replace("</interface>",'<function name="FixtureTask"/></interface>').replace("</component>",'<script type="text/brightscript" uri="pkg:/components/Common.brs"/><script type="text/brightscript" uri="pkg:/components/CatalogScreen.brs"/></component>');
 write("CatalogScreen.xml",xml);
 write("CatalogScreen.brs",read(src+"components/CatalogScreen/CatalogScreen.brs")+"\nfunction FixtureTask() as Dynamic\nreturn m.transportTask\nend function");
 const shared=read(src+"source/WatchPersistence/WatchPersistenceContext.brs");
 write("Common.brs",[read(src+"source/VodCatalogPageProbe.brs"),read(src+"source/VodCatalogPageNumber.brs"),routine(shared,"IsWatchScope"),routine(shared,"WatchContextId"),routine(read(src+"source/ChannelUtilities.brs"),"SafeStr"),...["Api_OpTask","Api_ParseOp","Api_ReadReturnCode"].map(n=>routine(portal,n)),`
function FixtureContextOwner() as Object
    if m.top.HasField("fixtureScope") then return m.top
    return m.top.GetParent()
end function
function CurrentWatchScope() as Dynamic
    owner=FixtureContextOwner()
    if owner.fixtureScope="" then return invalid
    return owner.fixtureScope
end function
function CurrentPortalCatalogContext() as Dynamic
    owner=FixtureContextOwner()
    if owner.fixtureProvider="" then return invalid
    return owner.fixtureProvider
end function
function v4a21() as Object
    return {version:"fixture"}
end function
function v4a32(op as String,args as Object) as String
    return FormatJson({operation:op,args:args})
end function
function Api_BuildPortalUrls(op as String,k as Object) as Object
    return ["https://fixture.invalid/never-network"]
end function
function Api_PortalHeaders(k as Object) as Object
    return {}
end function`].join("\n"));
  const detailXml=read(src+"components/VodDetailScreen/VodDetailScreen.xml").replace(/  <script[^\n]*\n/g,"").replace("</interface>",'<function name="FixtureTask"/></interface>').replace("</component>",'<script type="text/brightscript" uri="pkg:/components/Common.brs"/><script type="text/brightscript" uri="pkg:/components/VodDetailScreen.brs"/></component>');
 write("VodDetailScreen.xml",detailXml);
 write("VodDetailScreen.brs",read(src+"components/VodDetailScreen/VodDetailScreen.brs")+"\nfunction FixtureTask() as Dynamic\nreturn m.transportTask\nend function");
write("PortalRequestTask.xml",'<component name="PortalRequestTask" extends="Group"><interface><field id="url" type="string"/><field id="urls" type="array"/><field id="headers" type="assocarray"/><field id="body" type="string"/><field id="control" type="string"/><field id="rawResp" type="string" alwaysNotify="true"/><field id="error" type="string" alwaysNotify="true"/></interface></component>');
 write("HomeProbe.xml",'<component name="HomeProbe" extends="Group"><interface><function name="Probe"/><field id="fixtureScope" type="string"/><field id="fixtureProvider" type="string"/><field id="vodContentId" type="string"/><field id="vodSeriesContentId" type="string"/></interface><script type="text/brightscript" uri="pkg:/components/Common.brs"/><script type="text/brightscript" uri="pkg:/components/HomeProbe.brs"/></component>');
 const names=["SetSection","ChooseCat","LoadCategoriesForSection","LoadItemsForCurrentCategory","CurrentVodPageIdentity","VodPageIdentityMatches","CurrentVodPageCacheKey","LoadVodPage","TakeVodPageOwner","RetireVodPageOwner","OnVodPageResp","OnVodPageError","FinishVodPageFailure","MaybeLoadMoreVod","IsVodSection","IsHomeShelf","IsVodFavoriteShelf","IsLiveSection","IsFavCat","GetCatId","RetireCatalogItemTask","RestoreVodPageCache","SetGridError","ReadLiveCatalogCacheEntry","TakeLiveColumnsTask","OnCategoriesResp","OnCategoriesError","ResolveLiveCatalogAdmission","LiveCategoryArray","InjectFavCategory","OnItemsResp","OnItemsError","LiveCatalogRequestContextCurrent","OpenItem","OpenVodDetail","StartVodDetailRequest","TakeVodDetailTask","RetireVodDetailTask","OnVodDetailResp","OnVodDetailError","ApplyVodDetailData","HasPlayableEpisodeId","IsLocked","IsSeries","IsAvailableVodSeasonRow","VodContentVersion","VodCodecKey","VodCodecScopePrefix","ItemCode","PlayVodDetail","StartVodDetailPlayback","OfferVodResumeChoice","StartVodPlayback","CloseVodDetail","ClosePlayer","RetireVodDetailWarning","HistoryAdd","ReadRawHistoryRows","ConfirmedHistoryStorageMatches","RestoreConfirmedHistoryStorage","HasValidCatalogIdentity"];
 const nav=body.match(/    m.NAV = \[[\s\S]*?^    \]/m)[0];
 const genres=body.match(/    m.VOD_GENRES = \[[\s\S]*?^    \]/m)[0];
 const program=[`function IncludeRetainedTechnicalContext() as Boolean\nreturn ${phase==="green"}\nend function`,...names.map(n=>routine(body,n).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureHistoryRegistry()")),routine(read(src+"components/HomeScreen/SearchCatalog.brs"),"RetireSearchTask"),read(src+"source/VodCatalogPageData.brs"),routine(read(src+"source/ProtocolAndParentalControls.brs"),"HasVodSeasonRestrictionShape"),read(src+"components/HomeScreen/VodPageRequestOwnerAdapter.brs"),read(src+"components/HomeScreen/VodDetailRequestOwnerAdapter.brs"),read(src+"components/HomeScreen/VodMetadataCache.brs"),read(src+"components/HomeScreen/HistoryDescriptor.brs"),read(src+"source/WatchPersistence/WatchProgressStore.brs").replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureHistoryRegistry()"),read(src+"components/VideoPlayer/vod/VodWatchProgress.brs"),...["ImageUrlsForItem","ExpandPosterFallbacks","UrlHost","IsSafeArtworkHost","RewriteUrlHost"].map(n=>routine(read(src+"components/HomeScreen/CatalogPosterArtwork.brs"),n)),fixture("check_value.brs"),fixture("VodDetailContextJourneyFixture.brs").replace("__FIXTURE_NAV__",nav).replace("__FIXTURE_GENRES__",genres)].join("\n");
 write("HomeProbe.brs",program);
 const main=join(srcDir,"Main.brs");
 writeFileSync(main,`sub Main()
 scene=CreateObject("roSGNode","Scene")
 node=scene.CreateChild("HomeProbe")
 node.CallFunc("Probe")
end sub`);
 const r=runDirectedBrs(brs,["-r",root,main],{encoding:"utf8",timeout:15000});
 assert.ifError(r.error);
 assert.equal(r.status,0,r.stderr);
 assert.equal(r.stderr,"");
 process.stdout.write(r.stdout);
 const failures=[...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label);
 assert.deepEqual(failures,phase==="red"?[
  "Rejected foreign provider detail cannot start playback or write history",
  "Rejected old scope detail cannot start playback or write history",
  "Previously admitted detail cannot play after technical context changes",
  "Late modal start cannot play admitted detail in new scope"
 ]:[]);
 assert.equal([...r.stdout.matchAll(/^(PASS|FAIL) /gm)].length,phase==="green"?16:15);
} finally {rmSync(root,{recursive:true,force:true});}
