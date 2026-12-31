import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs,phase="green"]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const context=readFileSync(join(source,"source/WatchPersistence/WatchPersistenceContext.brs"),"utf8");
const utils=readFileSync(join(source,"source/ChannelUtilities.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const names=["LastLiveLoad","SavePendingLive",...["ReadLastLiveRows","ProjectLastLiveRecord","LastLiveRegistryMatches","RestoreLastLiveRegistry"].filter(n=>routine(home,n))];
const code=names.map(n=>routine(home,n).replaceAll('CreateObject("roRegistrySection", "jglcustoms")',"FakeRegistry()"));
code.push(routine(utils,"SafeStr"),routine(context,"IsWatchScope"),routine(context,"WatchContextId"));
const startup=readFileSync(join(source,"components/HomeScreen/LiveStartupRecovery.brs"),"utf8");
code.push(...["FindLiveCategory","BeginLiveStartup","FindStartupChannel","LiveStartupPlayable"].map(n=>routine(startup,n)));
const work=mkdtempSync(join(tmpdir(),"xpr-last-live-scope-"));
try {
 const script=join(work,"Probe.brs");
 code.push(`function TestLegacyStorage() as Boolean\nreturn ${phase==="storage-red"}\nend function`,
 `function TestStorageOwner() as Boolean\nreturn ${phase.startsWith("owner-")}\nend function`,
`function TestFailedStorage() as Boolean\nreturn ${(phase==="storage-red"||phase==="storage-green")}\nend function`);
 writeFileSync(script,[...code,...["LastLiveScopeFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 if(phase.startsWith("owner-")) {
 const marks=[...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
 assert.equal(marks.length,18);
 const failures=marks.filter(row=>row[1]==="FAIL").map(row=>JSON.parse(row[2]).label);
 if(phase==="owner-red") assert.deepEqual(failures,["Stale last channel mutation preserves concurrent owner","Last channel flush conflict preserves replacement","Last channel conflict withdraws recovery marker","Fresh runtime reads only successor's last channel"]); else assert.deepEqual(failures,[]);
 } else assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),phase==="storage-red"?[...Array(13).fill("PASS"),"FAIL","PASS","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL","FAIL"]:Array(phase==="storage-green"?22:13).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
