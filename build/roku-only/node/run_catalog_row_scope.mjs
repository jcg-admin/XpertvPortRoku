/** Caracteriza la admisión real de páginas y resultados de búsqueda por contexto. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";
import {restrictionShape} from "./vod_restriction_fixture.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["red","green"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const routine=(body,name)=>{
  const match=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b","m"));
  assert.ok(match,name); return match[0];
};
const append=routine(read("components/HomeScreen/SearchCatalog.brs"),"AppendSearchRows");
const searchSupport=[];
if(append.includes("HasPlayableEpisodeId(")) searchSupport.push(routine(home,"HasPlayableEpisodeId"));
if(append.includes("WatchContextId(")) searchSupport.push(routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"WatchContextId"));
const code=[
  restrictionShape(read("source/ProtocolAndParentalControls.brs"),home,true),
  routine(home,"IsLocked"),
  routine(read("source/ChannelUtilities.brs"),"SafeStr"),
  routine(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope"),
  read("source/VodCatalogPageData.brs"),
  append, ...searchSupport,
  ...["CatalogRowScopeFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))
];
const dir=mkdtempSync(join(tmpdir(),"xpr-catalog-row-scope-"));
try{
  const entry=join(dir,"Probe.brs"); writeFileSync(entry,code.join("\n"));
  const result=runDirectedBrs(brs,["-r",dir,entry],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error); assert.equal(result.status,0,result.stderr); assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  const marks=[...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]);
  assert.deepEqual(marks,phase==="red"?["PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL"]:Array(9).fill("PASS"));
  assert.match(result.stdout,phase==="red"?/FAILURES= 8\s*$/:/FAILURES= 0\s*$/);
}finally{rmSync(dir,{recursive:true,force:true});}
