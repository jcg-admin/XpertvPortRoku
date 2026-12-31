import {addVodPageOwnerFixture} from "./vod_page_owner_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const context=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const portal=readFileSync(join(source,"source/PortalService/PortalSessionState.brs"),"utf8");
const code=["CurrentVodPageCacheKey","RememberVodPageCache","RestoreVodPageCache","StoreCatalogCacheEntry","IsHomeShelf"].map(n=>routine(home,n)).filter(Boolean);
if (!routine(home,"CurrentVodPageCacheKey")) code.push(`function CurrentVodPageCacheKey(identity = invalid as Dynamic) as Dynamic
 return invalid
end function
sub RememberVodPageCache(key as Dynamic, now as Integer)
end sub
function RestoreVodPageCache(now as Integer) as Boolean
 return false
end function`);
code.push(routine(portal,"CurrentPortalCatalogContext"));
code.push(restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),routine(context,"IsWatchScope"),routine(home,"LoadItemsForCurrentCategory"),routine(home,"OnVodPageResp"),routine(home,"OnVodPageError"),routine(home,"FinishVodPageFailure"),routine(home,"RetryFailedVodPage"),routine(home,"ChooseCat"),routine(home,"RetireCatalogItemTask").replace("sub RetireCatalogItemTask()","sub RetireCatalogItemTask()\n    m.retired++"),readFileSync(join(source,"source/VodCatalogPageData.brs"),"utf8"));
for (const name of ["VodCacheFocusId","UniqueVodCacheFocusIndex","RememberVodCacheFocus","HasCurrentVodCacheFocus","EnsureRowVisible","MarkVodCacheRetry"]) {
 const block=routine(home,name);
 if (block) code.push(block);
}
if (!routine(home,"RememberVodCacheFocus")) code.push("sub RememberVodCacheFocus()\nend sub", "function HasCurrentVodCacheFocus() as Boolean\nreturn false\nend function");
const metadata=readFileSync(join(source,"components/HomeScreen/VodMetadataCache.brs"),"utf8");
for (const name of ["VodCacheMetadataRow","VodCacheMetadataScalar","VodCacheArtwork"]) code.push(routine(metadata,name));
code.push(routine(home,"HasPlayableEpisodeId"));
const viewport=readFileSync(join(source,"source/CatalogViewport.brs"),"utf8");
code.push(routine(viewport,"CatalogViewportOffset"),routine(context,"WatchContextId"));
const response=routine(home,"OnVodPageResp");
if (routine(home,"VodCacheFocusId")) {
 const select=routine(home,"Select_");
 const enter=routine(home,"EnterContent");
 assert.match(select,/not retainedPartial and not retainedCached/);
 assert.match(enter,/id = "home" and not retainedCached/);
 assert.match(routine(home,"EnsureRowVisible"),/RememberVodCacheFocus\(\)/);
}
if (process.argv[4] === "boundary-red") {
 assert.ok(response.indexOf("RememberVodPageCache(") > response.indexOf("VodPageValidationError("));
 assert.ok(response.indexOf("RememberVodPageCache(") > response.indexOf("ResolveVodPageProgress("));
} else {
 const admission=routine(readFileSync(join(source,"source/VodCatalogPageData.brs"),"utf8"),"ResolveVodPageAdmission");
 assert.ok(admission);
 assert.ok(admission.indexOf("VodPageValidationError(") < admission.indexOf("MergeVodPageRows("));
 assert.ok(response.indexOf("ResolveVodPageAdmission(") >= 0);
 assert.ok(response.indexOf("RememberVodPageCache(") > response.indexOf("admission.acceptedPage"));
 assert.ok(response.indexOf("admission.acceptedPage") > response.indexOf('admission.state = "partial"'));
 assert.doesNotMatch(response,/\.assetList|\.totalSize|MergeVodPageRows\(|ResolveVodPageProgress\(/);
}
const work=mkdtempSync(join(tmpdir(),"xpr-vod-cache-"));
try {
 const script=join(work,"Probe.brs");
 const includeIntegerCases=!["boundary-red","provider-red","red"].includes(process.argv[4]);
 const blocks=[...code,"function IncludeIntegerCacheCases() as Boolean\nreturn "+includeIntegerCases+"\nend function",...["VodPageCacheFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))];
 writeFileSync(script,[...blocks,...liveCatalogCacheFunctions(source,blocks)].join("\n"));
 addVodPageOwnerFixture(script,home,source);
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),process.argv[4] === "boundary-red" ? [...Array(41).fill("PASS"),"FAIL","PASS","FAIL","PASS","PASS","PASS"] : process.argv[4] === "provider-red" ? [...Array(38).fill("PASS"),...Array(3).fill("FAIL")] : process.argv[4] === "red" ? [...Array(31).fill("PASS"),"FAIL","PASS","FAIL"] : Array(50).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
