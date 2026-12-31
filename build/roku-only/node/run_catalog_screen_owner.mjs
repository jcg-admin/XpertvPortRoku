/** Ejecuta transporte de ficha/temporada real y frontera Home sin Roku. */
import assert from "node:assert/strict";
import {mkdirSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";
const [source,brs,phase="green"]=process.argv.slice(2);
assert.ok(["green","diagnostic-red","stage-red","wire"].includes(phase));
const read=path=>readFileSync(join(source,path),"utf8");
const home=read("components/HomeScreen/HomeScreen.brs");
const transport=read("components/CatalogScreen/CatalogScreen.brs");
const adapter=read("components/HomeScreen/VodPageRequestOwnerAdapter.brs");
const probe=read("source/VodCatalogPageProbe.brs")+"\n"+read("source/VodCatalogPageNumber.brs");
assert.doesNotMatch(home,/Api_OpTask\("filter"/);
assert.match(adapter,/CreateChild\("CatalogScreen"\)/);
assert.match(adapter,/CallFunc\("RetireCatalogPageRequest",completed\)/);
const routine=(body,name)=>body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"))[0];
const scope=read("source/WatchPersistence/WatchPersistenceContext.brs");
const checks=["WatchContextId","IsWatchScope"].map(n=>routine(scope,n));
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const root=mkdtempSync(join(tmpdir(),"xpr-detail-screen-owner-"));
function verify(script,expected,failures=0) {
 const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);if(result.stderr) process.stdout.write(result.stdout);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 assert.equal(result.stdout.match(/^FAIL /gm)?.length ?? 0,failures);
 assert.equal(result.stdout.match(/^PASS /gm)?.length,expected);
}
try{
 const script=join(root,"probe.brs");
 writeFileSync(script,[routine(home,"SetGridError"),routine(read("source/ChannelUtilities.brs"),"SafeStr"),
 `function IncludeMalformedDetail() as Boolean\nreturn ${phase!=="diagnostic-red"}\nend function`,
 `function IncludeStageCases() as Boolean\nreturn ${phase!=="diagnostic-red"}\nend function`,fixture("GridErrorDiagnosticFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,phase==="diagnostic-red"?11:phase==="stage-red"?32:36,phase==="diagnostic-red"?12:phase==="stage-red"?4:0);
 if(phase!=="diagnostic-red") {

 writeFileSync(script,[probe,transport,...checks,fixture("CatalogScreenOwnerFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,19);
 const bound=transport.replace(/(not |if )CatalogPageContextCurrent\(/g,"$1m.CatalogPageContextCurrent(")
 .replace(/= (CurrentWatchScope|CurrentPortalCatalogContext)\(/g,"= m.$1(")
 .replace(/= Api_OpTask\(/g,"= m.Api_OpTask(")
 .replace(/^\s+RetireCatalogPageRequest\(\)/gm,"        m.RetireCatalogPageRequest()")
 .replace(/not TakeCatalogPageTransport\(/g,"not m.TakeCatalogPageTransport(");
 const common=fixture("CatalogScreenOwnerFixture.brs").split("function PageTicket")[0];
 const util=read("source/ChannelUtilities.brs");
 writeFileSync(script,[probe,bound,adapter,...["TakeVodPageOwner","RetireVodPageOwner","LoadVodPage","CurrentVodPageIdentity","VodPageIdentityMatches"].map(n=>routine(home,n)),...checks,routine(util,"SafeStr"),common,
 `function IncludeStageCases() as Boolean\nreturn true\nend function`,fixture("CatalogScreenBridgeFixture.brs"),fixture("check_value.brs")].join("\n"));
 verify(script,phase==="stage-red"?11:18,phase==="stage-red"?7:0);
 if(phase==="green" || phase==="wire") {
 // Custom roSGNode + XML interface: production owner and Home callback
 // routines execute without rewriting calls or manually invoking observers.
 const componentDir=join(root,"components"),sourceDir=join(root,"source");
 mkdirSync(componentDir);mkdirSync(sourceDir);
 const writeComponent=(name,body)=>writeFileSync(join(componentDir,name),body);
 const catalogXml=read("components/CatalogScreen/CatalogScreen.xml");
 const testXml=catalogXml.replace(/  <script[^\n]*\n/g,"")
   .replace("</interface>",'<function name="GetTransportForFixture"/></interface>')
   .replace("</component>",'<script type="text/brightscript" uri="pkg:/components/FixtureCommon.brs"/><script type="text/brightscript" uri="pkg:/components/CatalogScreen.brs"/></component>');
 writeComponent("CatalogScreen.xml",testXml);
 writeComponent("CatalogScreen.brs",transport+'\nfunction GetTransportForFixture() as Dynamic\nreturn m.transportTask\nend function');
 const commonReal=[probe,...checks,`function IncludeWireCases() as Boolean
 return ${phase==="wire"}
end function
function CurrentPortalCatalogContext() as Dynamic
 if IncludeWireCases()
  owner=m.top
  if not owner.HasField("fixtureCatalogContext") then owner=owner.GetParent()
  if owner <> invalid and owner.fixtureCatalogContext<>"" then return owner.fixtureCatalogContext
 end if
 return "provider"
end function
function CurrentWatchScope() as Dynamic
 if IncludeWireCases()
  owner=m.top
  if not owner.HasField("fixtureCatalogScope") then owner=owner.GetParent()
  if owner<>invalid and owner.fixtureCatalogScope<>""
   scope=owner.fixtureCatalogScope
   if scope="none" then return invalid
   return scope
  end if
 end if
 return invalid
end function
function Api_OpTask(op as String,args as Object) as Dynamic
 task=CreateObject("roSGNode","FixturePortalTask")
 task.columnId=args.columnId : task.page=args.page : task.tag=args.tag
 return task
end function
function Api_ParseOp(value as String) as Dynamic
 return ParseJson(value)
end function`].join("\n");
 writeComponent("FixtureCommon.brs",commonReal);
 writeComponent("FixturePortalTask.xml",'<component name="FixturePortalTask" extends="Group"><interface><field id="control" type="string" onChange="OnControl"/><field id="rawResp" type="string" alwaysNotify="true"/><field id="error" type="string" alwaysNotify="true"/><field id="columnId" type="integer"/><field id="page" type="integer"/><field id="tag" type="string"/></interface><script type="text/brightscript" uri="pkg:/components/FixturePortalTask.brs"/></component>');
 writeComponent("FixturePortalTask.brs",`sub OnControl()
    if m.top.control<>"RUN" or m.top.tag="deferred" then return
    if m.top.tag="error"
        m.top.error="timeout_20s"
    else
        m.top.rawResp=FormatJson({assetList:[{contentId:m.top.columnId.ToStr()+"-"+m.top.page.ToStr()}],totalSize:m.top.page})
    end if
end sub`);
 writeComponent("HomeProbe.xml",'<component name="HomeProbe" extends="Group"><interface><function name="RunCatalogChecks"/><field id="fixtureCatalogContext" type="string"/><field id="fixtureCatalogScope" type="string"/></interface><script type="text/brightscript" uri="pkg:/components/FixtureCommon.brs"/><script type="text/brightscript" uri="pkg:/components/HomeProbe.brs"/></component>');
 const homeParts=["CurrentVodPageIdentity","VodPageIdentityMatches","RetireVodPageOwner","TakeVodPageOwner","LoadVodPage","OnVodPageResp","OnVodPageError","FinishVodPageFailure","MaybeLoadMoreVod","IsVodSection","IsHomeShelf","IsVodFavoriteShelf","CurrentVodPageCacheKey"].map(n=>routine(home,n));
 writeComponent("HomeProbe.brs",[...homeParts,adapter,read("source/VodCatalogPageData.brs"),routine(read("source/ProtocolAndParentalControls.brs"),"HasVodSeasonRestrictionShape"),routine(util,"SafeStr"),fixture("CatalogScreenSceneGraphFixture.brs"),fixture("check_value.brs")].join("\n"));
 const main=join(sourceDir,"Main.brs");
 writeFileSync(main,`sub Main()
 scene=CreateObject("roSGNode","Scene")
 home=scene.CreateChild("HomeProbe")
 home.CallFunc("RunCatalogChecks")
end sub`);
 verify(main,phase==="wire"?51:11);
 // Reuse identical scene journey with a valid persisted scope/cache identity.
 writeComponent("FixtureCommon.brs",commonReal.replace("return invalid\nend function\nfunction Api_OpTask","return \"v1:"+"a".repeat(64)+"\"\nend function\nfunction Api_OpTask"));
 verify(main,phase==="wire"?51:11);
 }
 }
} finally {rmSync(root,{recursive:true,force:true});}
