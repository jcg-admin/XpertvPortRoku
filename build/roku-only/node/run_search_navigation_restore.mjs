import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const search=readFileSync(join(source,"components/HomeScreen/SearchCatalog.brs"),"utf8");
const names=["HandleRemoteKey","SetSection","EnterContent","LoadCategoriesForSection","IsVodSection","IsLiveSection","IsCatAdult","ApplyVodFilter","ItemCode","IsLocked","HasVodSeasonRestrictionShape"];
const parts=names.map(name=>{
  const m=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(m,name);return m[0];
});
const scope=readFileSync(join(source,"source/WatchPersistenceContext.brs"),"utf8").match(/^function IsWatchScope\([^\n]*\n[\s\S]*?^end function/m)[0];
parts.push(search,scope,readFileSync(join(source,"source/VodCatalogPageData.brs"),"utf8"),readFileSync(join(source,"source/CatalogSelection.brs"),"utf8"));
for(const name of ["SearchNavigationRestoreFixture.brs","check_value.brs"])parts.push(readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"));
const dir=mkdtempSync(join(tmpdir(),"xpr-search-restore-"));
try{
  const script=join(dir,"probe.brs");writeFileSync(script,parts.join("\n"));
  const r=runDirectedBrs(brs,["-r",dir,script],{encoding:"utf8",timeout:15000});
  assert.ifError(r.error);assert.equal(r.status,0,r.stderr);assert.equal(r.stderr,"");process.stdout.write(r.stdout);
  assert.equal(r.stdout.match(/^PASS /gm)?.length,26);assert.doesNotMatch(r.stdout,/^FAIL /m);
} finally{rmSync(dir,{recursive:true,force:true});}
