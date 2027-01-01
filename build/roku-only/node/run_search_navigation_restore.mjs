import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {searchRequestOwnerFixture} from "./live_catalog_context_fixture.mjs";
import {liveCatalogCacheFunctions} from "./live_catalog_cache_fixture.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs,mode]=process.argv.slice(2);
const providerContext=mode?.startsWith("provider-context-") ?? false;
const explicitKeyboard=mode?.startsWith("keyboard-confirmation-") ?? false;
const inflight=mode==="inflight" || explicitKeyboard;
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const writesOnly=home.includes("m.searchHasHistoryButton");
const search=readFileSync(join(source,"components/HomeScreen/SearchCatalog.brs"),"utf8");
const names=["HandleRemoteKey","IsHomeShelf","SetSection","EnterContent","LoadCategoriesForSection","IsVodSection","IsLiveSection","IsCatAdult","ApplyVodFilter","ItemCode","IsLocked","HasPlayableEpisodeId"];
if(inflight) names.push("MoveBack","Select_","ShowSearchDialog","OnSearchButton","OnSearchClosed","CommitSearchDialogTerm");
const parts=names.map(name=>{
  const m=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(m,name);return m[0].replace(/CreateObject\("roSGNode",\s*"(?:Standard)?KeyboardDialog"\)/g,"MakeInflightKeyboard()");
});
const persistence=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const identity=persistence.match(/^function WatchContextId\([^\n]*\n[\s\S]*?^end function/m)[0];
const scope=persistence.match(/^function IsWatchScope\([^\n]*\n[\s\S]*?^end function/m)[0];
parts.push(restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),home),search.replace('CreateObject("roSGNode", "StandardMessageDialog")', "MakeInflightKeyboard()"),scope,identity,readFileSync(join(source,"source/VodCatalogPageData.brs"),"utf8"),readFileSync(join(source,"source/CatalogSelection.brs"),"utf8"));
parts.push(readFileSync(join(source,"components/HomeScreen/HistoryDescriptor.brs"),"utf8").match(/^function HistoryDescriptorText\([^\n]*\)[\s\S]*?^end function/m)[0]);
const portal=readFileSync(join(source,"source/PortalService/PortalSessionState.brs"),"utf8");
parts.push(portal.match(/^function CurrentPortalCatalogContext\([^\n]*\)[\s\S]*?^end function/m)[0]);
parts.push(`function IncludeDirectSearchReturn() as Boolean\nreturn ${mode === "green"}\nend function`);
parts.push(`function IncludeProviderContext() as Boolean
return ${providerContext}
end function`);
parts.push(`function DirectSearchOwnershipEnabled() as Boolean\nreturn ${search.includes("if not preserveType and catalogContext <> invalid")}\nend function`);
parts.push(`function IncludeDirectSearchContract() as Boolean\nreturn ${explicitKeyboard}\nend function`);
parts.push(`function IncludeTechnicalDialogBinding() as Boolean\nreturn ${explicitKeyboard}\nend function`);
parts.push(`function IncludeWriteOnlyKeyboard() as Boolean\nreturn ${writesOnly}\nend function`);
parts.push(`function IncludeExplicitKeyboard() as Boolean\nreturn ${explicitKeyboard}\nend function`);
parts.push(`function IncludeInflightSearch() as Boolean\nreturn ${inflight}\nend function`);
if(inflight && home.includes("NonnegativeVodCatalogInteger(event.GetData())")) parts.push(readFileSync(join(source,"source/VodCatalogPageNumber.brs"),"utf8"));
if(inflight) parts.push(readFileSync(join(source,"source/CatalogViewport.brs"),"utf8").match(/^function CatalogGridBackRegion\([^\n]*\)[\s\S]*?^end function/m)[0]);
for(const name of ["SearchNavigationRestoreFixture.brs","check_value.brs"]){
 let fixture=readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
 if(inflight) for(const symbol of ["ShowSearchDialog","Select_","MoveBack"]) fixture=fixture.replace(new RegExp("^(sub|function) "+symbol+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"),"");
 parts.push(fixture);
}
const dir=mkdtempSync(join(tmpdir(),"xpr-search-restore-"));
try{
  parts.push(...liveCatalogCacheFunctions(source,parts));
  parts.push(...searchRequestOwnerFixture(parts));
  const script=join(dir,"probe.brs");writeFileSync(script,parts.join("\n"));addLivePreviewOwnerFixture(script);
  const r=runDirectedBrs(brs,["-r",dir,script],{encoding:"utf8",timeout:15000});
  assert.ifError(r.error);assert.equal(r.status,0,r.stderr);assert.equal(r.stderr,"");process.stdout.write(r.stdout);
  if (providerContext) {
    const failures=[...r.stdout.matchAll(/^FAIL (\{.*\})/gm)].map(row=>JSON.parse(row[1]).label);
    if (mode==="provider-context-red") {
      assert.deepEqual(failures,[
        "Provider context change rejects owned stale result before parsing",
        "Provider context change rejects stale error before license handling",
        "Same local watch scope cannot restore another technical snapshot",
        "Retired context cannot retry old query or page",
        "Identical query after technical change starts a distinct owner",
        "Stale predecessor cannot consume new owner",
        "Same technical context publishes valid result",
        "Direct access without watch scope also rejects stale technical owner",
        "Unavailable provider context cannot allocate a search owner"
      ]);
    } else {
      assert.equal(failures.length,0);
      assert.equal(r.stdout.match(/^PASS /gm)?.length,41);
    }
  } else if (mode === "keyboard-confirmation-red") {
    const failures = [...r.stdout.matchAll(/^FAIL (\{.*\})/gm)].map(row => JSON.parse(row[1]).label);
    assert.deepEqual(failures,[
      "Keyboard Back alone cancels without creating a new search",
      "False wasClosed notification preserves keyboard and observers",
      "Another dialog owns scene so stale confirmation cannot submit or steal focus",
    ]);
    assert.equal(r.stdout.match(/^PASS /gm)?.length,27);
  } else {
    assert.equal(r.stdout.match(/^PASS /gm)?.length,explicitKeyboard?(writesOnly?40:39):inflight?(writesOnly?26:25):mode==="green"?35:31);assert.doesNotMatch(r.stdout,/^FAIL /m);
  }
} finally{rmSync(dir,{recursive:true,force:true});}
