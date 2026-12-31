/** Ejecuta transporte de ficha/temporada real y frontera Home sin Roku. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs]=process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const transport=read("components/CatalogScreen/CatalogScreen.brs");
const adapter=read("components/HomeScreen/VodPageRequestOwnerAdapter.brs");
assert.doesNotMatch(home,/Api_OpTask\("filter"/);
assert.match(adapter,/CreateChild\("CatalogScreen"\)/);
assert.match(adapter,/CallFunc\("RetireCatalogPageRequest",completed\)/);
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
 writeFileSync(script,[transport,...checks,fixture("CatalogScreenOwnerFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,19);
 const bound=transport.replace(/(not |if )CatalogPageContextCurrent\(/g,"$1m.CatalogPageContextCurrent(")
 .replace(/= (CurrentWatchScope|CurrentPortalCatalogContext)\(/g,"= m.$1(")
 .replace(/= Api_OpTask\(/g,"= m.Api_OpTask(")
 .replace(/^\s+RetireCatalogPageRequest\(\)/gm,"        m.RetireCatalogPageRequest()")
 .replace(/not TakeCatalogPageTransport\(/g,"not m.TakeCatalogPageTransport(");
 const common=fixture("CatalogScreenOwnerFixture.brs").split("function PageTicket")[0];
 const util=read("source/ChannelUtilities.brs");
 writeFileSync(script,[bound,adapter,...["TakeVodPageOwner","RetireVodPageOwner","LoadVodPage","CurrentVodPageIdentity","VodPageIdentityMatches"].map(n=>routine(home,n)),...checks,routine(util,"SafeStr"),common,fixture("CatalogScreenBridgeFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,11);
} finally {rmSync(root,{recursive:true,force:true});}
