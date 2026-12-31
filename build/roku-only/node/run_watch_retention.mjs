/** Comprueba retención por contexto y conservación de datos no vinculados. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
const body=(readFileSync(join(source,"components/VideoPlayer/vod/VodWatchProgress.brs"),"utf8")+"\n"+readFileSync(join(source,"source/WatchPersistence/WatchProgressStore.brs"),"utf8"))
  .replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"RetentionRegistry()");
const scope=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8")
  .match(/^function IsWatchScope\([^\n]*\n[\s\S]*?^end function/m)?.[0];
assert.ok(scope);
const work=mkdtempSync(join(tmpdir(),"xpr-watch-retention-"));
try {
  const script=join(work,"probe.brs");
  writeFileSync(script,[scope,body,...["WatchRetentionTests.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
  const r=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
  assert.equal(r.status,0,r.stderr);assert.equal(r.stderr,"");
  console.log(r.stdout);
  const marks=[...r.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
  assert.equal(marks.length,7);
  const failed=marks.filter(x=>x[1]==="FAIL").map(x=>JSON.parse(x[2]).label);
  if(phase==="green")assert.deepEqual(failed,[]);
  else assert.ok(failed.includes("Other contexts and unbound rows survive new progress")&&failed.includes("Corrupt registry is never overwritten"));
} finally {rmSync(work,{recursive:true,force:true});}
