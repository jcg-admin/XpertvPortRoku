/** Ejecuta transporte de ficha/temporada real y frontera Home sin Roku. */
import assert from "node:assert/strict";
import {mkdirSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","red","snapshot-red","load-red","guard-red","view-red"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const transport=read("components/CatalogScreen/CatalogScreen.brs");
const adapter=read("components/HomeScreen/VodPageRequestOwnerAdapter.brs");
const pageNumber=read("source/VodCatalogPageNumber.brs");
const probe=read("source/VodCatalogPageProbe.brs")+"\n"+pageNumber;
assert.doesNotMatch(home,/Api_OpTask\("filter"/);
assert.match(adapter,/CreateChild\("CatalogScreen"\)/);
assert.match(adapter,/CallFunc\("RetireCatalogPageRequest",completed\)/);
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"))[0];
const scope=read("source/WatchPersistence/WatchPersistenceContext.brs");
const checks=["WatchContextId","IsWatchScope"].map(n=>routine(scope,n));
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const root=mkdtempSync(join(tmpdir(),"xpr-catalog-page-identity-"));
function verify(script,expected,failures=0) {
 const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 assert.equal(result.stdout.match(/^FAIL /gm)?.length ?? 0,failures);
 assert.equal(result.stdout.match(/^PASS /gm)?.length,expected);
}
try{
 const script=join(root,"probe.brs");
 const snapshot=[probe,routine(home,"CurrentVodPageIdentity"),routine(home,"CurrentVodPageCacheKey"),routine(home,"VodPageIdentityMatches"),...checks,"function IncludeGuardCases() as Boolean\nreturn "+(phase==="green"||phase==="guard-red")+"\nend function","function IncludeIntegerCases() as Boolean\nreturn "+(phase==="green")+"\nend function",fixture("CatalogIdentitySnapshotFixture.brs"),fixture("check_value.brs")].join("\n");
 writeFileSync(script,snapshot);
 if(phase!=="red" && phase!=="view-red") verify(script,phase==="snapshot-red"?4:phase==="green"?34:7,phase==="snapshot-red"?3:phase==="guard-red"?11:0);
 if(phase==="green") {
  // BRS 0.45 can box an Integer as roInt, but not construct the Roku
  // roInteger alias. Simulate only the observed Type label, keeping the
  // actual boxed numeric value and production conversion unchanged.
  const aliasType=`function FixturePageType(value as Dynamic) as String
  if Type(value)="roInt" then return "roInteger"
  return Type(value)
end function`;
  writeFileSync(script,snapshot.replace("IsVodCatalogIntegerType(Type(value))","IsVodCatalogIntegerType(FixturePageType(value))").replace("IsVodCatalogIntegerType(Type(page))","IsVodCatalogIntegerType(FixturePageType(page))")+"\n"+aliasType);
  verify(script,34);
 }
 if(phase!=="snapshot-red" && phase!=="guard-red") {
 const bound=transport.replace(/(not |if )CatalogPageContextCurrent\(/g,"$1m.CatalogPageContextCurrent(")
 .replace(/= (CurrentWatchScope|CurrentPortalCatalogContext)\(/g,"= m.$1(")
 .replace(/= Api_OpTask\(/g,"= m.Api_OpTask(")
 .replace(/^\s+RetireCatalogPageRequest\(\)/gm,"        m.RetireCatalogPageRequest()")
 .replace(/not TakeCatalogPageTransport\(/g,"not m.TakeCatalogPageTransport(");
 const common=fixture("CatalogScreenOwnerFixture.brs").split("function PageTicket")[0];
 let bridge=fixture("CatalogScreenBridgeFixture.brs").split("sub Main()")[0];
 bridge=bridge.replace('if name="GetCatalogPageRequest" then return m.GetCatalogPageRequest()', 'if name="GetCatalogPageRequest"\n if m.noTerminalGetter=true and m.requestState="finished" then return invalid\n return m.GetCatalogPageRequest()\n end if')
 .replace('return section="vod"','return section="vod" or section="anime"')
 .replace('owner.top=owner','owner.top=owner\n owner.watchScope=m.homeScope')
 .replace('function CurrentVodPageCacheKey(identity = invalid as Dynamic) as Dynamic\n    return invalid','function CurrentVodPageCacheKey(identity = invalid as Dynamic) as Dynamic\n    return m.cacheKey')
 .replace('m.providerContext="provider" : m.watchScope=invalid','m.providerContext="provider" : m.watchScope=invalid : m.cacheKey=invalid')
 .replace('owner.parent=invalid','owner.parent=invalid\n if m.replaceOnDetach=true\n    m.homeState.pendingVodPage=2\n    m.homeState.vodPageRequestGeneration++\n    m.homeState.vodPageRequestOwner=FixtureTask("successor")\n    m.homeState.vodPageRequestBinding={owner:m.homeState.vodPageRequestOwner,ticket:{page:2,generation:m.homeState.vodPageRequestGeneration}}\n    m.homeState.vodLoadingMore=true\n end if');
 const names=["TakeVodPageOwner","RetireVodPageOwner","LoadVodPage","CurrentVodPageIdentity","VodPageIdentityMatches","SetGridError"];
 writeFileSync(script,[probe,bound,adapter,...names.map(n=>routine(home,n)),...checks,routine(read("source/ChannelUtilities.brs"),"SafeStr"),common,bridge,fixture("CatalogPageIdentityFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,phase==="red"?9:phase==="load-red"?28:phase==="view-red"?29:35,phase==="red"?24:phase==="load-red"?5:phase==="view-red"?4:0);
 }
} finally {rmSync(root,{recursive:true,force:true});}
