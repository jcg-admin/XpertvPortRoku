import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
const [source,brs]=process.argv.slice(2);
const home=readFileSync(join(source,"components/HomeScreen/HomeScreen.brs"),"utf8");
const context=readFileSync(join(source,"source/WatchPersistenceContext.brs"),"utf8");
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\n[\\s\\S]*?^end \\1","m"))?.[0];
const code=["CurrentVodPageCacheKey","RememberVodPageCache","RestoreVodPageCache","StoreCatalogCacheEntry"].map(n=>routine(home,n)).filter(Boolean);
if (!routine(home,"CurrentVodPageCacheKey")) code.push(`function CurrentVodPageCacheKey() as Dynamic
 return invalid
end function
sub RememberVodPageCache(key as Dynamic, now as Integer)
end sub
function RestoreVodPageCache(now as Integer) as Boolean
 return false
end function`);
code.push(routine(context,"IsWatchScope"),routine(home,"LoadItemsForCurrentCategory"),routine(home,"OnVodPageResp"));
const response=routine(home,"OnVodPageResp");
assert.ok(response.indexOf("RememberVodPageCache(") > response.indexOf("VodPageValidationError("));
assert.ok(response.indexOf("RememberVodPageCache(") > response.indexOf("ResolveVodPageProgress("));
const work=mkdtempSync(join(tmpdir(),"xpr-vod-cache-"));
try {
 const script=join(work,"Probe.brs");
 writeFileSync(script,[...code,...["VodPageCacheFixture.brs","check_value.brs"].map(name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"))].join("\n"));
 const result=runDirectedBrs(brs,["-r",work,script],{encoding:"utf8",timeout:15000});
 assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 console.log(result.stdout);
 assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),Array(16).fill("PASS"));
} finally {rmSync(work,{recursive:true,force:true});}
