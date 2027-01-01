import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","live-descriptor-red","live-descriptor-green","preservation-red","preservation-green","home-red","home-green","recent-live-red","recent-live-green","direct-key-red","direct-key-green","storage-red","storage-green","storage-owner-red","storage-owner-green","overview-red","overview-green","overview-read-red","overview-read-green","overview-filter-red","overview-filter-green","overview-single-red","overview-single-green","overview-options-red","overview-options-green","overview-focus-red","overview-focus-green"].includes(phase));
const homeShelf=phase.startsWith("home-");
const recentLive=phase.startsWith("recent-live-");
const overview=phase.startsWith("overview-");
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const watch=(readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")+"\n"+readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8"));
const scope=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const routine=(s,n)=>{const m=s.match(new RegExp("^(sub|function) "+n+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));assert.ok(m,n);return m[0];};
const names=["FavLoad","FavSave","ReadFavoriteGroups","FavItems","ItemCode","IsLocked","HasValidCatalogIdentity","IsAvailableVodSeasonRow","IsSeries","IsVodSection","IsLiveSection","LoadCategoriesForSection","LoadItemsForCurrentCategory","ChooseCat","OpenItem","DoOpenItem","ToggleFav","ToggleFavItem","GetCatId","HandleRemoteKey","IsHomeShelf","IsVodFilterContext","IsCatAdult"];
for(const n of ["IsVodFavoriteShelf","LoadFavoriteShelf","ShowVodFavoriteOptions","OnVodFavoriteChoice","ApplyVodFavoriteChoice","RetireVodFavoriteDialog","LoadHomeFavoriteShelf","HomeFavoriteKind","IsCurrentHomeFavoriteItem","LoadHomeRecentLiveShelf","OpenHomeRecentLiveItem","HomeRecentWatchingRows","LoadHomeRecentShelf","OpenHomeRecentItem","IsCurrentHomeRecentItem","LoadHomeContinueShelf","OpenHomeContinueItem","IsCurrentHomeContinueItem"])
  if(new RegExp("^(sub|function) "+n+"\\(","m").test(home))names.push(n);
for(const n of ["FavoriteStorageMatches","RecoverFavoriteStorage","PersistFavoriteStorage"]) if(new RegExp("^function "+n+"\\(","m").test(home)) names.push(n);
if(overview) names.push("Move","Select_");
const extra=join(source,"components/HomeScreen/VodFavorites.brs");
const projection=join(source,"components/HomeScreen/HomeContinueWatching.brs");
const code=[restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),...names.map(n=>routine(home,n).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureRegistry()").replaceAll('CreateObject("roSGNode", "StandardMessageDialog")',"FixtureDialog()").replaceAll("InStr(name,", "InStr(1, name,")),
   ...(/^function IsWatchInteger\(/m.test(watch)?[routine(watch,"IsWatchInteger")]:[]),routine(watch,"IsWatchProgressId"),routine(watch,"IsWatchProgressRecord"),routine(scope,"IsWatchScope"),
   ...["HistoryDescriptorText","HistoryDescriptorIdentityType","HistoryDescriptorId","ProjectHistoryDescriptor"].map(n=>routine(readFileSync(join(source,"components/HomeScreen/HistoryDescriptor.brs"),"utf8"),n)),
   routine(readFileSync(join(source,"components/HomeScreen/CatalogPosterArtwork.brs"),"utf8"),"ImageUrlsForItem"),
   routine(readFileSync(join(source,"components/HomeScreen/VodMetadataCache.brs"),"utf8"),"VodCacheArtwork"),
   ...(existsSync(projection)?[readFileSync(projection,"utf8")]:[]),
   ...(existsSync(extra)?[readFileSync(extra,"utf8").replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FixtureRegistry()")]:[]),
   ...((homeShelf||recentLive||overview)?[routine(home,"ApplyVodFilter"),readFileSync(join(source,"source/CatalogSelection.brs"),"utf8")]:[]),
   ...["VodFavoritesFixture.brs","check_value.brs"].map(n=>{let fixture=readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8");if(homeShelf||recentLive||overview)fixture=fixture.replace(/^sub ApplyVodFilter\([^\n]*\)[\s\S]*?^end sub/m,"");return fixture;})];
if(home.includes("ProjectLiveFavoriteDescriptor(")) code.push(readFileSync(join(source,"components/HomeScreen/LiveFavorites.brs"),"utf8"));
const overviewPath=join(source,"components/HomeScreen/HomeOverview.brs");
if(existsSync(overviewPath)) {
  code.push(readFileSync(overviewPath,"utf8"));
  const metadata=readFileSync(join(source,"components/HomeScreen/VodMetadataCache.brs"),"utf8");
  code.push(...["VodMetadataCacheKey","VodMetadataCacheContextPrefix","VodMetadataCacheContextMatches","ReadVodMetadataCache"].map(n=>routine(metadata,n)));
  code.push(...["VodContentVersion","HasPlayableEpisodeId"].map(n=>routine(home,n)));
  code.push(routine(scope,"WatchContextId"));
  code.push(routine(readFileSync(join(source,"components/HomeScreen/VodDetailLayout.brs"),"utf8"),"VodPanoramicSources"));
  if(readFileSync(overviewPath,"utf8").includes("HomeOverviewLiveArtwork(")){
    const hydration=readFileSync(join(source,"components/HomeScreen/HistoryArtworkHydration.brs"),"utf8");
    const artwork=readFileSync(join(source,"components/HomeScreen/CatalogPosterArtwork.brs"),"utf8");
    code.push(...["HomeOverviewLiveArtwork","HistoryArtworkColumnAllowed","HistoryArtworkCandidate","HistoryArtworkSafeUri"].map(n=>routine(hydration,n)));
    code.push("function HistoryArtworkNow() as Integer\nreturn 1000\nend function");
    code.push(...["UrlHost","IsSafeArtworkHost"].map(n=>routine(artwork,n)));
  }
  code.push(...readFileSync(join(source,"source/VisualTheme.brs"),"utf8").split("\n").filter(line=>/^function (GRID_COLS|GRID_GAP|TILE_W|CH_TILE_H|TILE_LABEL_H|THEME_TEXT|THEME_SURFACE|THEME_ACCENT_LT)\(/.test(line)));
}
code.push(`function CheckFavoriteStorageLegacyBaseline() as Boolean\nreturn ${phase==="storage-red"}\nend function`,
 `function CheckFavoriteStorageOwnership() as Boolean\nreturn ${phase.startsWith("storage-owner-")}\nend function`,
 `function CheckFavoriteStorage() as Boolean\nreturn ${phase==="storage-red"||phase==="storage-green"}\nend function`,
 `function CheckOverviewFavoriteOptions() as Boolean\nreturn ${phase.startsWith("overview-options-")}\nend function`,
 `function CheckOverviewFavoriteOptionsExtended() as Boolean\nreturn ${phase==="overview-options-green"}\nend function`,
 `function CheckOverviewSingle() as Boolean\nreturn ${phase.startsWith("overview-single-")}\nend function`,
 `function CheckOverviewFilter() as Boolean\nreturn ${phase.startsWith("overview-filter-")}\nend function`,
 `function CheckOverviewReads() as Boolean\nreturn ${phase.startsWith("overview-read-")}\nend function`,
 `function CheckOverviewFocus() as Boolean\nreturn ${phase.startsWith("overview-focus-")}\nend function`,
 `function CheckOverviewHero() as Boolean\nreturn ${phase==="overview-green"}\nend function`,
 `function CheckHomeOverview() as Boolean\nreturn ${phase==="overview-green"||phase==="overview-red"}\nend function`,
 `function CheckDirectLiveKeys() as Boolean\nreturn ${phase.startsWith("direct-key-")}\nend function`,
 `function CheckHomeRecentLive() as Boolean\nreturn ${recentLive}\nend function`,
 `function CheckHomeFavoriteShelves() as Boolean\nreturn ${homeShelf}\nend function`,
 `function CheckLiveDescriptor() as Boolean\nreturn ${phase.startsWith("live-descriptor-")}\nend function`,
 `function CheckLiveDescriptorMalformed() as Boolean\nreturn ${phase==="live-descriptor-green"}\nend function`,
 `function CheckVodPreservation() as Boolean\nreturn ${phase.startsWith("preservation-")}\nend function`);
const dir=mkdtempSync(join(tmpdir(),"xpr-vod-fav-"));
try{code.push(...catalogRowContextSupport(source,code));code.push(...liveCatalogCacheFunctions(source,code));const f=join(dir,"probe.brs");writeFileSync(f,code.join("\n"));addLivePreviewOwnerFixture(f);
const r=runDirectedBrs(brs,["-r",dir,f],{encoding:"utf8",timeout:15000});
assert.ifError(r.error);assert.equal(r.status,0,r.stderr);assert.equal(r.stderr,"");process.stdout.write(r.stdout);
if(phase.startsWith("storage-owner-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
   assert.equal(marks.length,16);
   const failed=marks.filter(row=>row[1]==="FAIL").map(row=>JSON.parse(row[2]).label);
   if(phase.endsWith("-red")) assert.deepEqual(failed,["live","vod"].flatMap(kind=>["Stale read rejects ","Stale read preserves concurrent bytes ","Post-flush replacement preserves owner bytes ","Reload cannot recover over foreign bytes ","Other owner does not consume pending snapshot ","Original owner cannot overwrite conflict on retry ","Fresh runtime reads only replacement owner's favorite "].map(label=>label+kind))); else assert.deepEqual(failed,[]);
} else if(phase.startsWith("storage-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,phase==="storage-red"?["PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","PASS","FAIL","FAIL","FAIL","FAIL","PASS","FAIL","PASS"]:Array(15).fill("PASS"));
} else if(phase.startsWith("overview-options-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,phase.endsWith("-red")?[...Array(4).fill("FAIL"),"PASS"]:Array(9).fill("PASS"));
} else if(phase.startsWith("overview-single-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,phase.endsWith("-red")?["FAIL","FAIL","FAIL","PASS"]:Array(4).fill("PASS"));
} else if(phase.startsWith("overview-filter-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,phase.endsWith("-red")?["FAIL","PASS"]:Array(2).fill("PASS"));
} else if(phase.startsWith("overview-read-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,Array(2).fill(phase.endsWith("-red")?"FAIL":"PASS"));
} else if(phase.startsWith("overview-focus-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,phase.endsWith("-red")?["PASS","FAIL","PASS","FAIL","FAIL"]:Array(5).fill("PASS"));
} else if(overview) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,phase==="overview-red"?["FAIL","FAIL","PASS",...Array(6).fill("FAIL")]:Array(49).fill("PASS"));
} else if(phase.startsWith("direct-key-")) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.deepEqual(marks,Array(6).fill(phase.endsWith("-red")?"FAIL":"PASS"));
} else if(recentLive) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
   assert.equal(marks.length,phase==="recent-live-green"?10:7);
   if(phase==="recent-live-green") assert.deepEqual(marks,Array(10).fill("PASS"));
   else assert.ok(marks.filter(row=>row==="FAIL").length>=4);
} else if(homeShelf) {
   const marks=[...r.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
   assert.equal(marks.length, 14);
   const errors=marks.filter(([_,status])=>status==="FAIL").map(([_,__,json])=>JSON.parse(json).label);
   const expected=phase==="home-red"?[
       "Inicio exposes both real typed VOD favorite shelves",
       "Movie shelf is local and projects only admitted movies",
       "Series shelf is local and distinguishes the same child ID",
       "Returning to the local shelf preserves the selected content ID",
       "Successful removal refreshes the visible Home favorite shelf",
       "Local scope switch cannot open the previously visible favorite",
       "Scope switch refreshes only the current context favorite rows"
   ]:[];
   assert.deepEqual(errors,expected);
 } else {
 assert.equal(r.stdout.match(/^PASS /gm)?.length,phase==="live-descriptor-green"?33:phase==="live-descriptor-red"?25:phase.startsWith("preservation-")?49:34);
if(phase==="live-descriptor-red") assert.equal(r.stdout.match(/^FAIL /gm)?.length,2);
else assert.doesNotMatch(r.stdout,/^FAIL /m);
 }
}finally{rmSync(dir,{recursive:true,force:true});}
