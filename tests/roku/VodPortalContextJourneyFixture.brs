' Recorrido de propietarios reales sin red, credenciales ni permisos físicos.
sub init()
    m.NAV=[{id:"vod",vodCol:76177},{id:"vod",vodCol:76178},{id:"vod",vodCol:76180},{id:"anime",vodCol:76178},{id:"home",vodCol:76177}]
    m.categories=[{tag:""}]
    m.navIdx=0 : m.catIdx=0
    m.vodFilter="all"
end sub
sub PrepareSceneCatalog(index as Integer,tag as String)
    RetireVodPageOwner()
    m.navIdx=index
    m.categories=[{tag:tag}]
    m.rawItems=[] : m.items=[] : m.gridIdx=0 : m.rowOffset=0
    m.vodPage=0 : m.vodTotal=0 : m.gridState="loading"
    m.vodLoadingMore=false : m.vodFailedPage=invalid : m.vodRetryInFlight=false
    m.fixtureError=invalid
end sub
sub SetFixtureSession(provider as String,user as Dynamic,marker as Dynamic,migration=invalid as Dynamic,binding=invalid as Dynamic)
    s={portalCode:provider,kv:"synthetic",userId:user,watchScope:marker,watchMigrationScope:migration,watchMigrationBinding:binding}
    m.global.fixtureSessionJson=FormatJson(s)
end sub
function FixtureEnvelope(id as String) as String
    return FormatJson({returnCode:0,data:{assetList:[{contentId:id}],totalSize:1}})
end function
sub CheckProfile(label as String,expectedScope as Dynamic)
    for index=0 to 4
        PrepareSceneCatalog(index,"deferred")
        LoadVodPage(1)
        owner=m.vodPageRequestOwner
        valid=owner<>invalid
        if valid
            snapshot=owner.CallFunc("ProbeContext")
            valid=CurrentWatchScope()=expectedScope and snapshot.scope=expectedScope and CurrentPortalCatalogContext()=snapshot.context
            ' Home conserva índices de vista; el hijo sólo posee el transporte.
            homeTicket=CurrentVodPageTicket()
            transportTicket=owner.CallFunc("GetCatalogPageRequest")
            valid=valid and Type(homeTicket)="roAssociativeArray" and Type(transportTicket)="roAssociativeArray"
            if Type(homeTicket)="roAssociativeArray" and Type(transportTicket)="roAssociativeArray"
                valid=valid and VodPageIdentityMatches(homeTicket,1) and homeTicket.navIndex=index and homeTicket.categoryIndex=m.catIdx
                valid=valid and homeTicket.generation=m.vodPageRequestGeneration and not transportTicket.DoesExist("navIndex") and not transportTicket.DoesExist("categoryIndex")
                valid=valid and transportTicket.Count()=8
                for each field in ["sectionId","columnId","tag","page","scope","catalogContext","generation","cacheKey"]
                    valid=valid and transportTicket.DoesExist(field) and Type(transportTicket[field])=Type(homeTicket[field]) and transportTicket[field]=homeTicket[field]
                end for
            end if
            task=owner.CallFunc("GetTransportForFixture")
            valid=valid and task.columnId=m.NAV[index].vodCol and task.page=1
            task.rawResp=FixtureEnvelope("owned")
            valid=valid and m.vodPage=1 and m.gridState="ready" and m.items.Count()=1 and m.items[0].contentId="owned" and m.vodPageRequestOwner=invalid
        end if
        check_value(label+" view "+index.ToStr(),true,valid)
    end for
end sub
function RunProfiles() as Boolean
    m.failures=0
    m.global.AddFields({fixtureSessionJson:"",xprEmbeddedLibrary:true,xprWatchStorageUnavailable:false})
    for each profile in FixtureProfiles()
        SetFixtureSession(profile.provider,profile.user,profile.scope,profile.migration,profile.proof)
        CheckProfile(profile.label,profile.expected)
    end for
    SetFixtureSession("alpha","tech",FixtureLocalScope())
    m.global.xprWatchStorageUnavailable=true
    CheckProfile("Global local storage guard",invalid)
    m.global.xprWatchStorageUnavailable=false
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    SetFixtureSession("alpha","new-tech",FixtureLocalScope())
    task.rawResp=FixtureEnvelope("owned")
    check_value("Renewed technical ID retains same provider-local request",true,m.vodPage=1 and m.items.Count()=1)
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    m.global.xprWatchStorageUnavailable=true
    task.rawResp=FixtureEnvelope("foreign")
    check_value("Scope guard transition rejects in-flight response",true,m.fixtureError="context_changed" and m.items.Count()=0 and m.vodPageRequestOwner=invalid)
    m.global.xprWatchStorageUnavailable=false
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    SetFixtureSession("beta","tech",FixtureOtherScope())
    task.rawResp=FixtureEnvelope("foreign")
    check_value("Provider transition rejects in-flight response",true,m.fixtureError="context_changed" and m.items.Count()=0 and m.vodPageRequestOwner=invalid)
    m.watchStorageUnavailable=true
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    check_value("Asymmetric local-only guard fails at start",true,m.fixtureError="catalog_start_unavailable" and m.vodPageRequestOwner=invalid)
    m.watchStorageUnavailable=false
    SetFixtureSession("alpha","tech",invalid)
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    PrepareSceneCatalog(1,"deferred")
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    successor=owner.CallFunc("GetTransportForFixture")
    check_value("Retired transport STOP before replacement",true,task.control="STOP" and not task.IsSameNode(successor))
    task.rawResp=FixtureEnvelope("retired")
    check_value("Retired transport cannot publish into successor",true,m.items.Count()=0 and m.vodPageRequestOwner.IsSameNode(owner))
    successor.rawResp=FixtureEnvelope("current")
    check_value("Successor admits valid envelope exactly once",true,m.vodPage=1 and m.items.Count()=1 and m.items[0].contentId="current" and m.vodPageRequestOwner=invalid)
    for each sample in [{raw:"[]",expected:"invalid_response"},{raw:FormatJson({data:{assetList:[]}}),expected:"invalid_response"},{raw:FormatJson({returnCode:1,data:{assetList:[{contentId:"denied"}]}}),expected:"invalid_response"},{raw:FormatJson({returnCode:0,data:"bad-cipher"}),expected:"invalid_response"},{raw:FormatJson({returnCode:0,data:{items:[]}}),expected:"invalid_list"},{raw:FormatJson({returnCode:0,data:{assetList:[{contentId:"foreign",_historyScope:FixtureOtherScope()}]}}),expected:"invalid_list"}]
        PrepareSceneCatalog(0,"deferred")
        LoadVodPage(1)
        task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
        task.rawResp=sample.raw
        check_value("Stable identity rejects invalid envelope/list "+sample.expected,true,m.fixtureError=sample.expected and m.items.Count()=0 and m.vodPageRequestOwner=invalid)
    end for
    PrepareSceneCatalog(0,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    task.rawResp=FormatJson({returnCode:"0",data:"fixture-cipher-ok"})
    check_value("String return code and decoded synthetic payload admitted",true,m.items.Count()=1 and m.items[0].contentId="cipher-row" and m.vodPageRequestOwner=invalid)
    PrepareSceneCatalog(4,"deferred")
    LoadVodPage(1)
    task=m.vodPageRequestOwner.CallFunc("GetTransportForFixture")
    task.rawResp=FormatJson({returnCode:0,data:{recommendList:[{assetList:[{contentId:"recommended"}]}],totalSize:1}})
    check_value("Home recommendation envelope admitted",true,m.items.Count()=1 and m.items[0].contentId="recommended" and m.vodPageRequestOwner=invalid)
    print "FAILURES=";m.failures
    return m.failures=0
end function
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ApplyVodFilter(keepSelection as Boolean)
    m.items=m.rawItems : m.gridState="ready"
end sub
sub MaybeEnterPending()
end sub
sub SetGridError(context as String,detail as Dynamic)
    m.gridState="error" : m.fixtureError=detail
end sub
sub MarkVodCacheRetry(key as Dynamic,page as Dynamic)
end sub
sub RememberVodPageCache(key as Dynamic,now as Integer)
end sub
function Api_LicenseGone(err as Dynamic) as Boolean
    return false
end function
function GRID_COLS() as Integer
    return 5
end function
function Tern(flag as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
