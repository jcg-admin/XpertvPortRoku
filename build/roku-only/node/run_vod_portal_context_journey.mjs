/** Comprueba sobres Portal y contexto real mediante propietarios SceneGraph. */
import assert from "node:assert/strict";
import {createHash} from "node:crypto";
import {mkdirSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source,brs]=process.argv.slice(2);
assert.ok(source&&brs);
const read=path=>readFileSync(join(source,path),"utf8");
const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
const routine=(body,name)=>{
 const inline=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*: end \\1\\s*$","m"));
 if(inline)return inline[0];
 const match=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1\\b","m"));
 assert.ok(match,name); return match[0];
};
const collect=(path,names)=>names.map(name=>routine(read(path),name));
const portal="source/PortalService/PortalSessionState.brs";
const watch="source/WatchPersistence/WatchPersistenceContext.brs";
const util="source/ChannelUtilities.brs";
const api="components/PortalService/PortalApi.brs";
const digest=value=>"v1:"+createHash("sha256").update(value).digest("hex");
const localA="watch-local-v1:5:alpha", localB="watch-local-v1:4:beta";
const defaultPair="watch-local-v1:6:masnew", legacy="watch-v1:5:alpha4:tech";
const binding="watch-migration-v1:"+digest(localA)+":"+digest(legacy);
const digestCases=[localA,localB,defaultPair,legacy,binding];
const digestStub="function WatchScopeDigest(pair as String) as Dynamic\n"+
 digestCases.map(pair=>'    if pair = "'+pair+'" then return "'+digest(pair)+'"').join("\n")+
 "\n    return invalid\nend function";
const registry=routine(read(portal),"v4a25").replace(/^    reg = CreateObject\([^\n]+$/m,"    reg = FixtureRegistry()");
assert.match(registry,/reg = FixtureRegistry\(\)/);
const kit=routine(read(portal),"v4a21").replace("ReadAsciiFile(","FixtureReadAsciiFile(");
assert.match(kit,/FixtureReadAsciiFile\(/);
const parser=routine(read(api),"Api_ParseOp").replace(/m\.top\.getScene\(\)/i,"FixtureScene()");
assert.match(parser,/FixtureScene\(\)/);
const common=[read("source/VodCatalogPageProbe.brs"),read("source/VodCatalogPageNumber.brs"),
 ...collect(portal,["q9","v4a19","v4a21_activeKv","v4a26","CurrentPortalCatalogContext","IsPortalSessionStorageFlag","PortalSessionStorageUnavailable"]),
 registry,kit,...collect(watch,["WatchContextId","WatchScopePair","IsWatchScope","IsWatchStorageFlag","WatchStorageUnavailable","CurrentWatchScope","ProviderLocalWatchPair","LegacyVerifiedWatchScope","WatchMigrationBinding","VerifiedPendingWatchScope"]),
 ...collect(util,["SafeStr","IsValidStr","PackagedResourceUri"]),digestStub,
 parser,...collect(api,["Api_ReadReturnCode","Api_PortalSignalOwner"]),
 fixture("VodPortalContextBoundaryFixture.brs")
].join("\n");
const profileDefinitions=[
 ["provider local","alpha","tech",digest(localA),null,null,digest(localA)],
 ["renewed technical identity","alpha","new-tech",digest(localA),null,null,digest(localA)],
 ["default provider","masnew","tech",digest(defaultPair),null,null,digest(defaultPair)],
 ["direct scope unavailable","alpha",null,digest(localA),null,null,null],
 ["legacy verified","alpha","tech",digest(legacy),null,null,digest(legacy)],
 ["pending migration","alpha","tech",digest(localA),digest(legacy),digest(binding),digest(legacy)]
];
const literal=value=>value===null?"invalid":JSON.stringify(value);
const profiles="function FixtureProfiles() as Object\n    return [\n"+profileDefinitions.map(
 ([label,provider,user,scope,migration,proof,expected])=>"        {label:"+literal(label)+",provider:"+literal(provider)+",user:"+literal(user)+",scope:"+literal(scope)+",migration:"+literal(migration)+",proof:"+literal(proof)+",expected:"+literal(expected)+"}"
).join(",\n")+"\n    ]\nend function";
const scopes="function FixtureLocalScope() as String\n    return "+literal(digest(localA))+"\nend function\n"+
 "function FixtureOtherScope() as String\n    return "+literal(digest(localB))+"\nend function";
const root=mkdtempSync(join(tmpdir(),"xpr-vod-portal-context-"));
try {
 const write=(path,data)=>writeFileSync(join(root,path),data);
 mkdirSync(join(root,"components"));mkdirSync(join(root,"source"));
 write("manifest","title=VOD Portal Context Fixture\nmajor_version=1\n");
 write("components/FixtureCommon.brs",common);
 const catalogXml=read("components/CatalogScreen/CatalogScreen.xml")
   .replace(/<script[^>]*\/>/g,"")
   .replace("</interface>",'<function name="GetTransportForFixture"/><function name="ProbeContext"/></interface>')
   .replace("</component>",'<script type="text/brightscript" uri="pkg:/components/FixtureCommon.brs"/><script type="text/brightscript" uri="pkg:/components/CatalogScreen.brs"/></component>');
 write("components/CatalogScreen.xml",catalogXml);
 write("components/CatalogScreen.brs",read("components/CatalogScreen/CatalogScreen.brs")+`
function GetTransportForFixture() as Dynamic
    return m.transportTask
end function
function ProbeContext() as Object
    return {context:CurrentPortalCatalogContext(),scope:CurrentWatchScope()}
end function
`);
 write("components/FixturePortalTask.xml",'<component name="FixturePortalTask" extends="Group"><interface><field id="control" type="string"/><field id="rawResp" type="string" alwaysNotify="true"/><field id="error" type="string" alwaysNotify="true"/><field id="columnId" type="integer"/><field id="page" type="integer"/><field id="tag" type="string"/></interface></component>');
 write("components/HomeProbe.xml",'<component name="HomeProbe" extends="Group"><interface><function name="RunProfiles"/></interface><script type="text/brightscript" uri="pkg:/components/FixtureCommon.brs"/><script type="text/brightscript" uri="pkg:/components/HomeProbe.brs"/></component>');
 const home=collect("components/HomeScreen/HomeScreen.brs",["CurrentVodPageIdentity","VodPageIdentityMatches","RetireVodPageOwner","TakeVodPageOwner","LoadVodPage","OnVodPageResp","OnVodPageError","FinishVodPageFailure","MaybeLoadMoreVod","IsVodSection","IsHomeShelf","IsVodFavoriteShelf","CurrentVodPageCacheKey"]);
 write("components/HomeProbe.brs",[...home,read("components/HomeScreen/VodPageRequestOwnerAdapter.brs"),read("source/VodCatalogPageData.brs"),...collect("source/ProtocolAndParentalControls.brs",["HasVodSeasonRestrictionShape"]),profiles,scopes,fixture("VodPortalContextJourneyFixture.brs"),fixture("check_value.brs")].join("\n"));
 write("source/Main.brs",`sub Main()
 scene=CreateObject("roSGNode","Scene")
 home=scene.CreateChild("HomeProbe")
 home.CallFunc("RunProfiles")
end sub`);
 const result=runDirectedBrs(brs,["-r",root,join(root,"source/Main.brs")],{encoding:"utf8",timeout:20000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 assert.equal(result.stdout.match(/^FAIL /gm)?.length??0,0);
 assert.equal(result.stdout.match(/^PASS /gm)?.length,50);
 assert.match(result.stdout,/^FAILURES= 0\s*$/m);
} finally {rmSync(root,{recursive:true,force:true});}
