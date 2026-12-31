import {addVodPageOwnerFixture} from "./vod_page_owner_fixture.mjs";
import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {liveCatalogContextFunctions,searchCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const search=readFileSync(join(source,"components/HomeScreen/SearchCatalog.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const retire=routine(home,"RetireCatalogContext")??"sub RetireCatalogContext()\nend sub";
const code=[retire,routine(home,"RetireCatalogItemTask"),routine(search,"RetireSearchTask"),routine(home,"OnVodItemsResp"),routine(home,"OnCategoriesResp"),routine(home,"OnItemsResp"),routine(search,"TakeOwnedSearchTask"),...["FavLoad","FavSave"].map(n=>routine(home,n).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeFavoriteRegistry()"))];
for(const n of ["FavoriteStorageMatches","RecoverFavoriteStorage","PersistFavoriteStorage"]) if(new RegExp("^function "+n+"\\(","m").test(home)) code.push(routine(home,n));
assert.ok(code.every(Boolean));
code.push(...liveCatalogContextFunctions(source,code));
code.push(...searchCatalogContextFunctions(source,code));
if (routine(home,"RetireCatalogContext")) {
 const context=routine(home,"RetirePlaybackContext");
 assert.ok(context.indexOf("RetireCatalogContext()") < context.indexOf("ClosePlayer(false)"));
 assert.ok(context.indexOf('m.vodDetailMode = ""') < context.indexOf("ClosePlayer(false)"));
 const start=routine(home,"OnStart");
 assert.match(start,/m\.catalogContextNeedsReload = true[\s\S]*?LoadCategoriesForSection\(\)/);
}
const work=mkdtempSync(join(tmpdir(),"xpr-catalog-context-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[...code,...["CatalogContextRetirementFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));addLivePreviewOwnerFixture(script);addVodPageOwnerFixture(script,home,source);
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(13).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
