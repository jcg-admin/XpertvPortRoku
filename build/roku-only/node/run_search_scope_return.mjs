import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {searchCatalogContextFunctions} from "./live_catalog_context_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";

const [source,brs,phase]=process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const search=readFileSync(join(source,"components/HomeScreen/SearchCatalog.brs"),"utf8");
function routine(s,name) {
  const result=s.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(result,name);
  return result[0];
}
const temp=mkdtempSync(join(tmpdir(),"xpr-search-scope-return-"));
try {
  const script=join(temp,"Probe.brs");
  const blocks=[
    ...["HandleRemoteKey","IsHomeShelf","CloseVodDetail","ClosePlayer"].map(n=>routine(home,n)),
    ...["RetireSearchTask","TakeOwnedSearchTask","ClearRetiredSearchView"].map(n=>routine(search,n)),
    ...["SearchScopeReturnFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8"))
  ];
  writeFileSync(script,[...blocks,...searchCatalogContextFunctions(source,blocks)].join("\n"));addLivePreviewOwnerFixture(script);
  const result=runDirectedBrs(brs,["-r",temp,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  console.log(result.stdout);
  const rows=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
  const expected=["PASS",...Array(5).fill(phase==="red"?"FAIL":"PASS"),"PASS","PASS",...Array(4).fill(phase==="red"?"FAIL":"PASS"),"PASS",...Array(2).fill(phase==="red"?"FAIL":"PASS"),"PASS"];
  assert.deepEqual(rows,expected);
  assert.match(result.stdout,new RegExp("FAILURES= "+expected.filter(x=>x==="FAIL").length+"\\s*$"));
} finally {rmSync(temp,{recursive:true,force:true});}
