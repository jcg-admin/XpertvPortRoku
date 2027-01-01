/** Ejercita el propietario de arte con transporte y reloj sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"] = process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const routines=(path,names)=>names.map(name=>{
 const match=read(path).match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
 assert.ok(match,name);return match[0];
});
const home="components/HomeScreen/HomeScreen.brs";
const owner="components/HomeScreen/HistoryArtworkHydration.brs";
const homeSource=read(home);
assert.match(read("components/HomeScreen/HomeScreen.xml"),/HistoryArtworkHydration\.brs/);
assert.match(homeSource,/m\.rawItems\s*=\s*HistoryItems\(\)[\s\S]{0,400}StartHistoryArtworkHydration\(\)/);
assert.match(homeSource,/sub RetireCatalogItemTask\(\)[\s\S]{0,130}RetireHistoryArtwork\(\)/);
assert.doesNotMatch(read(owner),/CreateObject\("roRegistrySection"|\.Write\(/);
const ownerSource=phase==="mutation-red" ? read(owner).replace("row.posterUrl = url","' Mutation: drop visual application") : read(owner);
const returnCase=phase.startsWith("return-");
const parts=[
 "function IncludeQueueExpansion() as Boolean\nreturn "+(phase!=="queue-red")+"\nend function",
 "function IncludeHistoryIdentityAlias() as Boolean\nreturn "+(phase==="vod-green")+"\nend function",
 ...(returnCase?routines(home,["onKeyEvent","HandleRemoteKey","HandleVodDetailKey","CloseVodDetail","ClosePlayer","IsHomeShelf","IsLiveSection","IsVodSection"]):[]),
 ...(read(owner).includes("sub ResumeHistoryArtwork(")?[]:["sub ResumeHistoryArtwork()\nend sub"]),
 ownerSource.replace('return CreateObject("roDateTime").AsSeconds()',"return FixtureHistoryNow()").replace('CreateObject("roSGNode","Timer")',"FixtureArtworkTimer()"),
 ...routines(home,["RefreshHistoryScope","OnHalt"]),
 ...routines("components/MainScene/MainScene.brs",["OnShowSettings","OnSettingsAction"]).map(code=>code.replaceAll('m.homeScreen.CallFunc("RefreshHistoryScope", true)',"RefreshHistoryScope(true)").replaceAll('m.homeScreen.CallFunc("ResumeHistoryArtwork")',"FixtureResumeArtwork()")),
 read("components/MainScene/SceneOverlayNavigation.brs").replace("homeScreen.halt = true","homeScreen.halt = true\n    OnHalt({GetData:EventValue,payload:true})"),
 ...routines(home,["ReadLiveCatalogCacheEntry","ResolveLiveCatalogAdmission","LiveCategoryArray","IsCatAdult","IsLocked"]).map(code=>code.replaceAll("InStr(name,", "InStr(1,name,")),
 ...routines("source/ChannelUtilities.brs",["SafeStr"]),
 ...routines("source/WatchPersistence/WatchPersistenceContext.brs",["WatchContextId","IsWatchScope"]),
 ...routines("source/WatchPersistence/WatchProgressStore.brs",["IsWatchProgressId"]),
 ...routines("source/ProtocolAndParentalControls.brs",["HasVodSeasonRestrictionShape"]),
 ...routines("source/VodCatalogPageData.brs",["CatalogRowLocalScopeAllowed"]),
 ...routines("components/HomeScreen/LiveFavorites.brs",["LiveFavoriteIdentity","LiveFavoriteColumn"]),
 ...routines("components/HomeScreen/CatalogPosterArtwork.brs",["ImageUrlsForItem","UrlHost","IsSafeArtworkHost"]),
 ...routines("components/HomeScreen/VodMetadataCache.brs",["VodCacheArtwork"]),
 read("components/HomeScreen/HistoryDescriptor.brs"),
 ...["HistoryArtworkHydrationFixture.brs","check_value.brs"].map(name=>{
 let fixture=readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
 if(returnCase && name==="HistoryArtworkHydrationFixture.brs"){
  fixture=fixture.replace(/^sub ClosePlayer\([^\n]*\)[\s\S]*?^end sub/m,"").replace(/^sub CloseVodDetail\([^\n]*\)[\s\S]*?^end sub/m,"");
  fixture=fixture.replace("    CheckHistoryArtworkOverlay()","    CheckHistoryArtworkReturn()");
 }
 if(phase.startsWith("cold-") && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace("    CheckHistoryArtworkOverlay()","    CheckHistoryArtworkOverlay()\n    CheckHistoryArtworkCold()");
 if(["vod-red","vod-green"].includes(phase) && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace("    CheckHistoryArtworkOverlay()","    CheckHistoryArtworkOverlay()\n    CheckHistoryArtworkVod()");
 if(phase.startsWith("vod-type-") && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace("    CheckHistoryArtworkOverlay()","    CheckHistoryArtworkOverlay()\n    CheckHistoryArtworkTypeChange()");
 if(phase.startsWith("envelope-") && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace("    CheckHistoryArtworkOverlay()","    CheckHistoryArtworkOverlay()\n    CheckHistoryArtworkEnvelope()");
 if(phase.startsWith("owned-envelope-") && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace(/^sub Main\([^\n]*\)[\s\S]*?^end sub/m,"sub Main()\n    m.failures=0\n    CheckHistoryArtworkOwnedEnvelope()\n    print \"FAILURES=\";m.failures\nend sub");
 if(phase==="outer-artwork-green" && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace(/^sub Main\([^\n]*\)[\s\S]*?^end sub/m,"sub Main()\n    m.failures=0\n    CheckHistoryArtworkOuterPresentation()\n    print \"FAILURES=\";m.failures\nend sub");
 if(phase.startsWith("parent-pair-") && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace(/^sub Main\([^\n]*\)[\s\S]*?^end sub/m,"sub Main()\n    m.failures=0\n    CheckHistoryArtworkParentPair()\n    print \"FAILURES=\";m.failures\nend sub");
 if(phase.startsWith("queue-") && name==="HistoryArtworkHydrationFixture.brs") fixture=fixture.replace(/^sub Main\([^\n]*\)[\s\S]*?^end sub/m,"sub Main()\n    m.failures=0\n    CheckHistoryArtworkQueue()\n    print \"FAILURES=\";m.failures\nend sub");
 return fixture;
 }),
 ...(returnCase?[readFileSync(new URL("../../../tests/roku/HistoryArtworkReturnFixture.brs",import.meta.url),"utf8")]:[])
];
const dir=mkdtempSync(join(tmpdir(),"xpr-history-artwork-hydration-"));
try {
 const script=join(dir,"Probe.brs");writeFileSync(script,parts.join("\n"));
 const r=runDirectedBrs(brs,["-r",dir,script],{encoding:"utf8",timeout:15000});
 assert.ifError(r.error);assert.equal(r.status,0,r.stderr);assert.equal(r.stderr,"");
 process.stdout.write(r.stdout);
 if (phase==="mutation-red") { assert.match(r.stdout,/^FAIL .*One response hydrates both exact rows/m); assert.equal([...r.stdout.matchAll(/^FAIL /gm)].length,1); }
 else if(phase==="cold-red") { assert.match(r.stdout,/^FAIL .*Cold History requests provider columns first/m); assert.equal([...r.stdout.matchAll(/^FAIL /gm)].length,1); }
 else if(phase==="cold-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,41); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(phase==="vod-red") { assert.match(r.stdout,/^FAIL .*Cold VOD requests exact detail/m); assert.equal([...r.stdout.matchAll(/^FAIL /gm)].length,1); }
 else if(phase==="vod-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,51); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(phase==="vod-type-red") { assert.deepEqual([...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label),["VOD item type remains owned at application changed","VOD item type remains owned at application lost"]); assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,35); }
 else if(phase==="vod-type-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,37); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(phase==="envelope-red") { assert.deepEqual([...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label),["Reject foreign Live envelope before image assignment","Reject malformed or conflicting envelope outer-type","Reject malformed or conflicting envelope outer-parent","Reject malformed or conflicting envelope query-control","Reject malformed or conflicting envelope query-del"]); assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,35); }
 else if(phase==="envelope-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,40); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(phase==="owned-envelope-red") { assert.deepEqual([...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label),["Owned envelope identity and parent outer-id","Owned envelope identity and parent outer-parent"]); assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,6); }
 else if(phase==="owned-envelope-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,8); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(phase==="outer-artwork-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,14); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(phase.startsWith("parent-pair-")) { assert.equal([...r.stdout.matchAll(/^(PASS|FAIL) /gm)].length,9); assert.deepEqual([...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label),phase==="parent-pair-red"?["Distinct explicit episode parents admit a bounded artwork request","Exact parent response decorates only its own episode","Other parent request cannot borrow verified sibling artwork","Both explicit parent responses can independently decorate their episodes"]:[]); }
 else if(phase==="queue-red") { assert.equal([...r.stdout.matchAll(/^FAIL /gm)].length,3); assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,0); }
 else if(phase==="queue-green") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,3); assert.doesNotMatch(r.stdout,/^FAIL /m); }
 else if(returnCase) { const failures=[...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label); assert.deepEqual(failures,phase==="return-red"?["Movie Back restores History artwork","Direct Live Back restores History artwork","A second Back after retained detail returns to History"]:[]); assert.equal([...r.stdout.matchAll(/^(PASS|FAIL) /gm)].length,38); }
 else if(phase==="overlay-red") { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,31); assert.deepEqual([...r.stdout.matchAll(/^FAIL (.+)$/gm)].map(row=>JSON.parse(row[1]).label),["Owned return restarts artwork after focus","Duplicate return does not duplicate a current request","Changed persisted rows reject predecessor response"]); }
 else { assert.equal([...r.stdout.matchAll(/^PASS /gm)].length,34); assert.doesNotMatch(r.stdout,/^FAIL /m); }
} finally {rmSync(dir,{recursive:true,force:true});}
