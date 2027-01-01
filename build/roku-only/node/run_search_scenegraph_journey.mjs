/** Recorrido compuesto con nodos reales de brs, sin red ni permisos Roku. */
import assert from "node:assert/strict";
import {mkdirSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source,brs]=process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const routine=(body,name)=>{
  const match=body.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name); return match[0];
};
const collect=(path,names)=>names.map(name=>routine(read(path),name));
const home=collect("components/HomeScreen/HomeScreen.brs",[
 "onKeyEvent","HandleRemoteKey","Select_","SetSection","LoadCategoriesForSection","RenderCategories","EnterContent","ShowSearchDialog","OnSearchText","OnSearchButton","OnSearchClosed",
 "CommitSearchDialogTerm","ApplyVodFilter","IsLocked","HasPlayableEpisodeId",
 "IsVodFilterContext","IsVodSection","IsHomeShelf","ItemCode"
]).map(src=>src.replace(/CreateObject\("roSGNode",\s*"(?:Standard)?KeyboardDialog"\)/g,'CreateObject("roSGNode","FixtureKeyboard")')
 .replace(/m\.top\.GetScene\(\)/gi,"m.fixtureScene")
 .replace("scene.dialog = dlg",'if m.global.fixtureMode <> "rejected-presentation" then scene.dialog = dlg'));
const catalog=collect("components/HomeScreen/SearchCatalog.brs",[
 "SearchViewContextChanged","RetireSearchTask","TakeOwnedSearchTask","RunSearch","LoadSearchPage",
 "OnSearchResp","RequestMoreSearchResults","ResolveSearchPageAdmission","AppendSearchRows","OnSearchErr","FinishSearchPageFailure",
 "SearchRowKey","MergeSearchPageRows","SearchTypeFilterValue","SearchTypeFilterIndex","RenderSearchTypeTabs","HandleSearchTypeKey"
]);
const helpers=[
 read("source/VodCatalogPageNumber.brs"),
 ...collect("source/VisualTheme.brs",["Tern"]),
 ...collect("source/WatchPersistence/WatchPersistenceContext.brs",["WatchContextId","IsWatchScope"]),
 ...collect("source/ProtocolAndParentalControls.brs",["HasVodSeasonRestrictionShape"]),
 ...collect("source/VodCatalogPageData.brs",["CatalogRowLocalScopeAllowed","VodCatalogRowContextAllowed","IsMergeableVodRow","MergeVodPageRows"])
];
const api=collect("components/PortalService/PortalApi.brs",["Api_ParseOp","Api_ReadReturnCode"]).map(code=>code.replace("ParseJSON(rawResp)","FixtureParseOuter(rawResp)"));
const fixture=readFileSync(new URL("../../../tests/roku/SearchSceneGraphJourneyFixture.brs",import.meta.url),"utf8");
const root=mkdtempSync(join(tmpdir(),"xpr-search-journey-"));
try {
 const write=(path,data)=>writeFileSync(join(root,path),data);
 mkdirSync(join(root,"components"));mkdirSync(join(root,"source"));
 write("manifest","title=Search Journey Fixture\n");
 const portalSession=read("source/PortalService/PortalSessionState.brs");
 const portalRoute=read("components/PortalService/PortalRouting.brs");
 const portalApi=read("components/PortalService/PortalApi.brs");
 const scopeSource=read("source/WatchPersistence/WatchPersistenceContext.brs");
 const utility=read("source/ChannelUtilities.brs");
 const actualProvider=[
   ...["q9","v4a21_activeKv","v4a28","v4a29","v4a30","v4a31","v4a32","CurrentPortalCatalogContext"].map(n=>routine(portalSession,n)),
   ...["Api_NormalizePortalHost","Api_PortalHosts","Api_RemovePortalUrlScheme","Api_HostFromUrl","Api_BasePathOf","Api_BuildPortalUrls","Api_PlanPortalUrls"].map(n=>routine(portalRoute,n)),
   ...["SafeStr","IsValidStr"].map(n=>routine(utility,n)),
   routine(scopeSource,"CurrentWatchScope"),
   read("source/PortalValueFormatting.brs"),
   routine(portalApi,"Api_OpTask").replace('createObject("roSGNode", "PortalRequestTask")',"FixturePortalTask()")
 ];
 const provider=`
function v4a21() as Object
 version="fixture-version"
 if m.global.HasField("fixtureContextChanged") and m.global.fixtureContextChanged then version="fixture-successor"
 return {key:"fixture-key",kv:version,base:"https://fixture.invalid/api",hosts:["fixture.invalid"],ops:{search:{path:"/search-fixture",tpl:"{"+Chr(34)+"query"+Chr(34)+":"+Chr(34)+"{{value}}"+Chr(34)+","+Chr(34)+"page"+Chr(34)+":{{page}}"+"}"}}}
end function
function v4a25() as Object
 return {}
end function
function v4a26() as Boolean
 return false
end function
function WatchStorageUnavailable() as Boolean
 return false
end function
function v4a04(payload as String,key as String) as String
 return payload
end function
function Api_PreferredPortalHost() as String
 return ""
end function
function Api_DefaultPortalHosts() as Object
 return []
end function
function Api_PortalHeaders(config as Object) as Object
 return {}
end function
function FixturePortalTask() as Dynamic
 task=CreateObject("roSGNode","FixturePortalTask")
 m.global.fixtureTask=task
 return task
end function
function FixtureParseOuter(raw as String) as Dynamic
 outer=ParseJson(raw)
 if m.global.fixtureMode="context-during-decode" then m.global.fixtureContextChanged=true
 if m.global.fixtureMode="successor-during-decode"
    ' El sucesor se completa sincrónicamente antes de entregar el dato viejo.
    m.global.fixtureMode="valid"
    RunSearch("movie",true)
 end if
 if m.global.fixtureMode="boxed-envelope" and Type(outer)="roAssociativeArray"
    if Type(outer.data)="String"
        boxed=CreateObject("roString")
        boxed.SetString(outer.data)
        outer.data=boxed
    end if
 end if
 return outer
end function
function v4a05(encoded as String,key as String) as String
 if encoded<>"synthetic-envelope" then return ""
 return FormatJson({resourceResult:{resourceList:[{contentId:"movie-one",name:"Movie"}]},seriesResult:{seriesList:[{contentId:"series-one",name:"Series"}]}})
end function
function FixtureResponse(mode as String) as String
 data={resourceResult:{resourceList:[{contentId:"movie-one",name:"Película Ágil",cover:"https://fixture.invalid/movie.jpg"},{contentId:"locked",name:"Locked",isLock:true}]},seriesResult:{seriesList:[{contentId:"series-one",name:"Serie Ágil",cover:"https://fixture.invalid/series.jpg"}]}}
 if mode="successor-during-decode" then return FormatJson({returnCode:"0",data:{resourceResult:{resourceList:[{contentId:"retired-movie"}]},seriesResult:{seriesList:[{contentId:"retired-series"}]}}})
 if mode="encrypted" or mode="boxed-envelope" then return FormatJson({returnCode:"0",data:"synthetic-envelope"})
 if mode="bad-encrypted" then return FormatJson({returnCode:"0",data:"synthetic-bad"})
 if mode="partial" then data.seriesResult={seriesList:"malformed"}
 if mode="numeric"
    data={resourceResult:{resourceList:[{contentId:42,name:"Numeric movie"}]},seriesResult:{seriesList:[{contentId:2147483649&,name:"Numeric series"}]}}
    return FormatJson({returnCode:0,data:data})
 end if
 if mode="empty" then data={resourceResult:{resourceList:[]}}
 if mode="missing" then data={}
 return FormatJson({returnCode:"0",data:data})
end function
`;
 write("source/ProviderFixture.brs",[...actualProvider,provider].join("\n"));
 write("components/HomeProbe.xml",'<component name="HomeProbe" extends="Group"><interface><function name="ExecuteSearch"/></interface><script type="text/brightscript" uri="pkg:/source/ProviderFixture.brs"/><script type="text/brightscript" uri="pkg:/components/HomeProbe.brs"/><children><Group id="catRow"/><Group id="liveCatOverlay"/><SearchScreen id="searchScreen" visible="false"/></children></component>');
 write("components/HomeProbe.brs",[...home,...catalog,...helpers,...api,read("components/HomeScreen/SearchRequestOwnerAdapter.brs"),fixture].join("\n"));
 const xml=read("components/SearchScreen/SearchRequestOwner.xml").replace(/<script[^>]*\/>/g,"").replace("</component>",'<script type="text/brightscript" uri="pkg:/source/ProviderFixture.brs"/><script type="text/brightscript" uri="pkg:/components/SearchRequestOwner.brs"/></component>');
 write("components/SearchRequestOwner.xml",xml);
 write("components/SearchRequestOwner.brs",read("source/VodCatalogPageNumber.brs")+"\n"+read("components/SearchScreen/SearchRequestOwner.brs"));
 const visualXml=read("components/SearchScreen/SearchScreen.xml").replace(/<script[^>]*\/>/g,"").replace("</component>",'<script type="text/brightscript" uri="pkg:/components/SearchScreen.brs"/></component>');
 write("components/SearchScreen.xml",visualXml);
 write("components/SearchScreen.brs",read("source/VisualTheme.brs")+"\n"+read("components/SearchScreen/SearchScreen.brs"));
 const frameXml=read("components/FocusFrame/FocusFrame.xml").replace(/<script[^>]*\/>/g,"").replace("</component>",'<script type="text/brightscript" uri="pkg:/components/FocusFrame.brs"/></component>');
 write("components/FocusFrame.xml",frameXml);
 write("components/FocusFrame.brs",read("source/VisualTheme.brs")+"\n"+read("components/FocusFrame/FocusFrame.brs"));
 write("components/FixtureKeyboard.xml",'<component name="FixtureKeyboard" extends="Group"><interface><field id="title" type="string"/><field id="buttons" type="array"/><field id="text" type="string"/><field id="buttonSelected" type="integer" alwaysNotify="true"/><field id="close" type="boolean" onChange="CloseKeyboard"/><field id="wasClosed" type="boolean" alwaysNotify="true"/></interface><script type="text/brightscript" uri="pkg:/components/FixtureKeyboard.brs"/></component>');
 write("components/FixtureKeyboard.brs",'sub CloseKeyboard()\n if m.top.close and m.global.fixtureMode <> "event-no-data" and m.global.fixtureMode <> "wrong-close-field" then m.top.wasClosed=true\nend sub\n');
 write("components/FixturePortalTask.xml",'<component name="FixturePortalTask" extends="Group"><interface><field id="control" type="string" onChange="OnControl"/><field id="body" type="string"/><field id="url" type="string"/><field id="urls" type="array"/><field id="headers" type="assocarray"/><field id="rawResp" type="string" alwaysNotify="true"/><field id="error" type="string" alwaysNotify="true"/></interface><script type="text/brightscript" uri="pkg:/source/ProviderFixture.brs"/><script type="text/brightscript" uri="pkg:/components/FixturePortalTask.brs"/></component>');
 write("components/FixturePortalTask.brs",`sub OnControl()
 if m.top.control <> "RUN" then return
 payload=ParseJson(m.top.body)
 expected="movie"
 if m.global.fixtureMode="accent-query" then expected="PELÍCULA Ágil"
 mode=m.global.fixtureMode
 requests=m.global.fixtureQueries
 if Left(mode,5)="fold-"
    expected="PELÍCULA Ágil"
    if requests.Count()>0 then expected="pelicula agil"
    if mode="fold-same" then expected="movie"
    if mode="fold-decomposed"
       expected="PELÍCULA Ágil PINGÜINO"
       if requests.Count()>0 then expected="pelicula agil pinguino"
    end if
    if mode="fold-enye"
       expected="NIÑO ÁGIL"
       if requests.Count()>0 then expected="niño agil"
    end if
 end if
 expectedPage=1
 if mode="fold-page" and requests.Count()=2 then expectedPage=2
 if payload=invalid or payload.query<>expected or payload.page<>expectedPage or m.top.url<>"https://fixture.invalid/api/search-fixture" or m.top.urls.Count()<>1
    m.top.error="fixture-invalid-request"
    return
 end if
 requests.Push(payload.query)
 m.global.fixtureQueries=requests
 if mode="fold-error"
    m.top.error="offline"
    return
 end if
 if Left(mode,5)="fold-"
    if mode="fold-retired" then return
    if mode="fold-locked"
       m.top.rawResp=FormatJson({returnCode:"0",data:{resourceResult:{resourceList:[{contentId:"locked",name:"Locked",isLock:true}]},seriesResult:{seriesList:[]}}})
    else if mode="fold-partial"
       m.top.rawResp=FixtureResponse("partial")
    else if mode="fold-missing"
       m.top.rawResp=FixtureResponse("empty")
    else if mode="fold-empty" or mode="fold-same" or requests.Count()=1 or expectedPage=2
       m.top.rawResp=FormatJson({returnCode:"0",data:{resourceResult:{resourceList:[]},seriesResult:{seriesList:[]}}})
    else
       m.top.rawResp=FixtureResponse("valid")
    end if
    return
 end if
 if mode="retired" then return
 if mode="error"
    m.top.error="offline"
 else
    m.top.rawResp=FixtureResponse(mode)
 end if
end sub
`);
 write("source/Main.brs",`sub Main()
 for each mode in ["valid","partial","error","retired","cancel","stale-dialog","numeric","empty","missing","boxed","invalid-buttons","detached-keyboard","rejected-presentation","foreign-modal","event-no-data","wrong-close-field","accent-query","fold-found","fold-empty","fold-partial","fold-missing","fold-error","fold-page","fold-retired","fold-locked","fold-same","fold-decomposed","fold-enye","encrypted","boxed-envelope","bad-encrypted","context-during-decode","successor-during-decode"]
    scene=CreateObject("roSGNode","Scene")
    home=scene.CreateChild("HomeProbe")
    result=home.CallFunc("ExecuteSearch",scene,mode)
    print "RESULT " ; FormatJson(result)
 end for
end sub
`);
 const result=runDirectedBrs(brs,["-r",root,join(root,"source/Main.brs")],{encoding:"utf8",timeout:20000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);
 assert.equal(result.stderr,"");
 const rows=result.stdout.split("\n").filter(line=>line.startsWith("RESULT ")).map(line=>JSON.parse(line.slice(7)));
 assert.equal(rows.length,33,result.stdout);
 for(const row of rows.filter(row=>["boxed","invalid-buttons","detached-keyboard","rejected-presentation","foreign-modal","event-no-data","wrong-close-field","accent-query","fold-found","fold-empty","fold-partial","fold-missing","fold-error","fold-page","fold-retired","fold-locked","fold-same"].includes(row.mode))) console.log("KEYBOARD "+row.mode+": "+JSON.stringify({failed:row.failed,state:row.state,allocated:row.allocated,dialogRetired:row.dialogRetired,taskRetired:row.taskRetired}));
 for(const row of rows){
   assert.equal(row.failed,undefined);
   if(row.mode==="context-during-decode") assert.deepEqual(row.renderedIds,[],"Decode must not publish retired scope");
   if(row.mode==="successor-during-decode"){
     assert.deepEqual(row.queries,["movie","movie"],"Same query allocated a distinct owner");
     assert.deepEqual(row.renderedIds,["movie-one","series-one"],"Completed successor remains authoritative");
   }
   if(row.mode.startsWith("fold-")) {
      const expected=[row.mode==="fold-same"?"movie":"PELÍCULA Ágil"];
      if(["fold-found","fold-empty","fold-page"].includes(row.mode)) expected.push("pelicula agil");
      if(row.mode==="fold-page") expected.push("pelicula agil");
      if(row.mode==="fold-decomposed") expected.splice(0,expected.length,"PELÍCULA Ágil PINGÜINO","pelicula agil pinguino");
      if(row.mode==="fold-enye") expected.splice(0,expected.length,"NIÑO ÁGIL","niño agil");
      assert.deepEqual(row.queries,expected,row.mode);
      assert.equal(row.query,expected[0]);
   }
   assert.equal(row.dialogRetired,true,row.mode);
   assert.equal(row.taskRetired,true,row.mode);
   assert.equal(row.children,3,row.mode);
   assert.equal(row.screenVisible,true,row.mode);
   assert.equal(row.initialAction,true,row.mode);
   assert.equal(row.editAccessible,true,row.mode);
   assert.equal(row.controlGeometry,true,row.mode);
   if(row.mode==="numeric"){
     assert.equal(row.state,"ready");assert.equal(row.page,1);
     assert.deepEqual(row.renderedIds,[42,2147483649]);
     assert.equal(row.failedPage,false);assert.equal(row.partial,false);
   }else if(row.mode==="successor-during-decode"||row.mode==="encrypted"||row.mode==="boxed-envelope"||row.mode==="valid"||row.mode==="boxed"||row.mode==="event-no-data"||row.mode==="wrong-close-field"||row.mode==="accent-query"||row.mode==="fold-found"||row.mode==="fold-decomposed"||row.mode==="fold-enye"||row.mode==="fold-page"||(row.mode==="detached-keyboard"||row.mode==="rejected-presentation"||row.mode==="foreign-modal")){
     assert.equal(row.state,"ready");assert.equal(row.page,row.mode==="fold-page"?2:1);
     assert.deepEqual(row.renderedIds,["movie-one","series-one"]);
     assert.equal(row.failedPage,false);assert.equal(row.partial,false);
     if(row.mode==="accent-query") {assert.equal(row.query,"PELÍCULA Ágil"); assert.equal(row.items[0].name,"Película Ágil");assert.equal(row.items[1].cover,"https://fixture.invalid/series.jpg");}
   }else if(["partial","fold-partial"].includes(row.mode)){
     assert.deepEqual(row.renderedIds,["movie-one"]);
     assert.equal(row.page,0);assert.equal(row.failedPage,true);assert.equal(row.partial,true);
   }else{
     assert.deepEqual(row.renderedIds,[]);
     assert.equal(row.state,["error","missing","fold-error","bad-encrypted"].includes(row.mode)?"error":["retired","fold-retired"].includes(row.mode)?"loading":"empty");
   }
   assert.equal(row.allocated,!["cancel","stale-dialog","invalid-buttons"].includes(row.mode));
   if(["retired","fold-retired"].includes(row.mode)) assert.equal(row.stopped,true);
   console.log("PASS SceneGraph search "+row.mode);
 }
 const expectedHints={error:"OK para reintentar la búsqueda",missing:"OK para reintentar la búsqueda",empty:"Edita la búsqueda o cambia el filtro",retired:"Buscando títulos…"};
 const hints=rows.filter(row=>expectedHints[row.mode]).map(row=>({mode:row.mode,actual:row.controlHint,expected:expectedHints[row.mode]}));
 for(const hint of hints) console.log(`${hint.actual===hint.expected?"PASS":"FAIL"} Search control state ${hint.mode}`);
 assert.deepEqual(hints.map(row=>row.actual),hints.map(row=>row.expected));
 const tracePrefix="XPR_SEARCH_TRACE ";
 const traces=result.stdout.split("\n").filter(line=>line.startsWith(tracePrefix)).map(line=>JSON.parse(line.slice(tracePrefix.length)));
 const allowedStages=new Set(["keyboard","confirmation","submission","request","portal","transport","decode","admission","classification","grid","detail"]);
 const allowedResults=new Set(["scene_missing","modal_busy","allocation_failed","observer_failed","context_changed","presentation_failed","presented","invalid_button","accepted","cancelled","history","empty","submitted","context_unavailable","owner_unavailable","dispatched","config_unavailable","body_unavailable","route_unavailable","task_unavailable","task_prepared","started","response","error","invalid","partial","complete","alternate","published","retired_owner","successor_present","opened","restricted","object","not_object","admitted"]);
 assert.ok(traces.length>0,"Search trace is required for diagnosis");
 for(const trace of traces){
   assert.ok(Object.keys(trace).every(key=>["stage","result","page","rawCount","visibleCount","resourceGroup","seriesGroup","movieCount","seriesCount","kind"].includes(key)));
   assert.ok(allowedStages.has(trace.stage));assert.ok(allowedResults.has(trace.result));
   for(const key of ["page","rawCount","visibleCount","movieCount","seriesCount"]) if(key in trace) assert.ok(Number.isInteger(trace[key])&&trace[key]>=0);
   for(const key of ["resourceGroup","seriesGroup"]) if(key in trace) assert.equal(typeof trace[key],"boolean");
   if("kind" in trace) assert.ok(["movie","series"].includes(trace.kind));
 }
 for(const [stage,status] of [["keyboard","presented"],["confirmation","accepted"],["submission","submitted"],["portal","task_prepared"],["transport","response"],["decode","object"],["decode","invalid"],["classification","admitted"],["admission","invalid"],["admission","partial"],["admission","complete"],["admission","context_changed"],["grid","published"]]){
   assert.ok(traces.some(trace=>trace.stage===stage&&trace.result===status),stage+":"+status);
 }
 console.log("PASS Search trace contains only enumerated decisions and counts");
}finally{rmSync(root,{recursive:true,force:true});}
