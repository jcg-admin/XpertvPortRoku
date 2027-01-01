import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {catalogRowContextSupport} from "./catalog_row_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {existsSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs,mode="green"]=process.argv.slice(2);
const removal=mode==="remove-progress";
const overviewOptions=mode.startsWith("overview-options-");
const storageFixture=removal||overviewOptions;
const overviewReturn=mode==="overview-return";
const legacy=mode.startsWith("legacy-descriptor-");
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const routines=["LoadCategoriesForSection","LoadItemsForCurrentCategory","OpenItem","StartVodDetailPlayback","CloseVodDetail","IsVodSection","IsLiveSection","ApplyVodFilter","ItemCode","IsLocked","IsAvailableVodSeasonRow","HasValidCatalogIdentity"];
const extras=["HomeContinueWatchingRows","IsHomeShelf","LoadHomeContinueShelf","OpenHomeContinueItem","IsCurrentHomeContinueItem","HomeRecentWatchingRows","LoadHomeRecentShelf","IsCurrentHomeRecentItem","OpenHomeRecentItem","LoadHomeRecentLiveShelf","OpenHomeRecentLiveItem"];
for(const name of extras) if(home.includes(" "+name+"(") && new RegExp("^(function|sub) "+name+"\\(","m").test(home)) routines.push(name);
const extract=(text,name)=>{
  const match=text.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
};
const watch=(readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")+"\n"+readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8"));
const scope=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const projection=join(source,"components/HomeScreen/HomeContinueWatching.brs");
if(storageFixture) routines.push("HandleRemoteKey","IsSeries");
if(overviewOptions) routines.push("IsVodFilterContext","ToggleFav");
const overview=join(source,"components/HomeScreen/HomeOverview.brs");
const favoriteSource=readFileSync(join(source,"components/HomeScreen/VodFavorites.brs"),"utf8");
const parts=[restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),...routines.map(name=>extract(home,name)),readFileSync(join(source,"source/CatalogSelection.brs"),"utf8"),
    ...(existsSync(projection) ? [readFileSync(projection,"utf8").replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"RemoveFixtureRegistry()").replaceAll('CreateObject("roSGNode", "StandardMessageDialog")',"RemoveFixtureDialog()")] : []),
    ...(/^function IsWatchInteger\(/m.test(watch)?[extract(watch,"IsWatchInteger")]:[]),
    ...["IsWatchProgressId","IsWatchProgressRecord","FindVodWatchPosition"].map(name=>extract(watch,name)),
    extract(scope,"IsWatchScope"),
    `function IncludeOverviewOptions() as Boolean\nreturn ${overviewOptions}\nend function`,
    `function IncludeOverviewOptionsExtended() as Boolean\nreturn ${mode==="overview-options-green"}\nend function`,
    `function IncludeLegacyDescriptor() as Boolean\nreturn ${legacy}\nend function`,
    `function IncludeOverviewReturn() as Boolean\nreturn ${overviewReturn}\nend function`,
    `function IncludeRemoveProgress() as Boolean\nreturn ${removal}\nend function`,
    ...["FavoriteVodRows","VodFavoriteKind","VodFavoriteLabel","VodFavoriteKey"].map(name=>extract(favoriteSource,name)),
    ...(existsSync(overview)?[readFileSync(overview,"utf8")]:[]),
    readFileSync(join(source,"components/HomeScreen/HistoryDescriptor.brs"),"utf8"),
    extract(readFileSync(join(source,"components/HomeScreen/CatalogPosterArtwork.brs"),"utf8"),"ImageUrlsForItem"),
    ...(storageFixture?[
        extract(readFileSync(join(source,"components/HomeScreen/LiveFavorites.brs"),"utf8"),"LiveFavoriteRestrictionAllowed")]:[]),
    ...(storageFixture?[...(/^function WatchTrackLanguage\(/m.test(watch)?["WatchTrackLanguage","ProjectWatchRecord"]:[]),"ReadVodWatchRecords","ReadVodWatchSnapshot"].map(name=>extract(watch,name).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"RemoveFixtureRegistry()")):[]),
    extract(readFileSync(join(source,"components/HomeScreen/VodMetadataCache.brs"),"utf8"),"VodCacheArtwork"),
    ...["HomeContinueWatchingFixture.brs","check_value.brs"].map(name=>{let fixture=readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");fixture=fixture.replace(/^function VodCacheArtwork\([^\n]*\)[\s\S]*?^end function/m,"");if(overviewOptions)fixture=fixture.replace(/^function IsVodFilterContext\([^\n]*\)[\s\S]*?^end function/m,"");if(storageFixture)fixture=fixture.replace(/^function ReadVodWatchSnapshot\([^\n]*\)[\s\S]*?^end function/m,"");return fixture;})];
const dir=mkdtempSync(join(tmpdir(),"xpr-home-watch-"));
try {
  parts.push(...liveCatalogCacheFunctions(source,parts));
  parts.push(...catalogRowContextSupport(source,parts));
  // Cada escenario independiente conserva su propio plazo y el total original.
  // Los recorridos que modifican estado (reanudación y eliminación sucesiva)
  // se ejecutan completos dentro de un mismo proceso, sin reintentos.
  const shards = mode === "green"
    ? [{continuation:true,rejections:false,expected:11},{continuation:false,rejections:false,expected:10}]
    : removal
      ? [{continuation:false,rejections:true,expected:10},{continuation:false,rejections:false,expected:10}]
      : [{continuation:true,rejections:true,expected:mode==="overview-options-red"?1:overviewOptions?8:mode==="legacy-descriptor-red"?1:legacy?7:overviewReturn?3:21}];
  let output="";
  for (const shard of shards) {
    const script=join(dir,"probe.brs");
    const shardFunctions = [
      `function IncludeContinueJourney() as Boolean\nreturn ${shard.continuation}\nend function`,
      `function IncludeRemovalRejections() as Boolean\nreturn ${shard.rejections}\nend function`
    ];
    writeFileSync(script,[...parts,...shardFunctions].join("\n"));
    addLivePreviewOwnerFixture(script);
    const result=runDirectedBrs(brs,["-r",dir,script],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    assert.equal(result.stdout.match(/^PASS /gm)?.length,shard.expected);
    output += result.stdout;
  }
  if(mode==="overview-options-red") assert.equal(output.match(/^FAIL /gm)?.length,3);
  else if(mode==="legacy-descriptor-red") assert.equal(output.match(/^FAIL /gm)?.length,6);
  else assert.doesNotMatch(output,/^FAIL /m);
} finally {rmSync(dir,{recursive:true,force:true});}
