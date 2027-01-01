import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
const [source,brs,mode="green"]=process.argv.slice(2);
assert.ok(["red","green"].includes(mode));
const routines=(file,names)=>names.map(name=>{
  const match=readFileSync(join(source,file),"utf8").match(new RegExp("^(function|sub) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
});
const watchFile="source/WatchPersistence/WatchProgressStore.brs";
const watchSource=readFileSync(join(source,watchFile),"utf8");
const root=mkdtempSync(join(tmpdir(),"xpr-progress-readback-"));
try {
  const path=join(root,"probe.brs");
  writeFileSync(path,[
    ...routines("components/HomeScreen/HomeContinueWatching.brs",["RemoveHomeWatchProgress"]).map(code=>code.replace('CreateObject("roRegistrySection", "jglcustoms")',"Registry()")),
    ...routines(watchFile,[...(/^function IsWatchInteger\(/m.test(watchSource)?["IsWatchInteger"]:[]),"IsWatchProgressId","IsWatchProgressRecord"]),
    ...routines("source/WatchPersistence/WatchPersistenceContext.brs",["IsWatchScope"]),
    ...["HomeProgressReadbackFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))
  ].join("\n"));
  const result=runDirectedBrs(brs,["-r",root,path],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row=>row[1]),mode==="red"?["FAIL","FAIL","PASS"]:["PASS","PASS","PASS"]);
} finally {rmSync(root,{recursive:true,force:true});}
