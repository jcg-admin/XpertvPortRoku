/** Ejecuta transporte de ficha/temporada real y frontera Home sin Roku. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs]=process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const transport=read("components/VodDetailScreen/VodDetailScreen.brs");
const adapter=read("components/HomeScreen/VodDetailRequestOwnerAdapter.brs");
assert.doesNotMatch(home,/Api_OpTask\("itemData", \{ contentId: contentId, itemType: itemType \}/);
assert.match(adapter,/CreateChild\("VodDetailScreen"\)/);
assert.match(adapter,/CallFunc\("RetireDetailRequest"\)/);
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"))[0];
const scope=read("source/WatchPersistence/WatchPersistenceContext.brs");
const checks=["WatchContextId","IsWatchScope"].map(n=>routine(scope,n));
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const root=mkdtempSync(join(tmpdir(),"xpr-detail-screen-owner-"));
function verify(script,expected) {
 const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 assert.doesNotMatch(result.stdout,/^FAIL /m);
 assert.equal(result.stdout.match(/^PASS /gm)?.length,expected);
}
try{
 const script=join(root,"probe.brs");
 writeFileSync(script,[transport,...checks,fixture("VodDetailScreenOwnerFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,18);
 const bound=transport.replace(/(not |if )DetailContextCurrent\(/g,"$1m.DetailContextCurrent(")
 .replace(/= (CurrentWatchScope|CurrentPortalCatalogContext)\(/g,"= m.$1(")
 .replace(/= Api_OpTask\(/g,"= m.Api_OpTask(")
 .replace(/^\s+RetireDetailRequest\(\)/gm,"        m.RetireDetailRequest()")
 .replace(/not TakeDetailTransport\(/g,"not m.TakeDetailTransport(");
 const common=fixture("VodDetailScreenOwnerFixture.brs").split("function DetailTicket")[0];
 const util=read("source/ChannelUtilities.brs");
 writeFileSync(script,[bound,adapter,...["TakeVodDetailTask","RetireVodDetailTask","StartVodDetailRequest"].map(n=>routine(home,n)),...checks,routine(util,"SafeStr"),common,fixture("VodDetailScreenBridgeFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,11);
} finally {rmSync(root,{recursive:true,force:true});}
