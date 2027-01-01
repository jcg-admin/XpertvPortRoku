' Fronteras de registro, transportes y renderer; decisiones de Home reales.
sub init()
__FIXTURE_NAV__
__FIXTURE_GENRES__
    m.navIdx=1 : m.navCursor=1 : m.catIdx=0 : m.categories=[]
    m.player={visible:false,CallFunc:FixturePlayerCall}
    m.vodFilter="all" : m.seriesMode=false
    m.rawItems=[] : m.items=[] : m.gridIdx=0 : m.rowOffset=0
end sub
function FixtureChildren(count as Integer, index as Integer) as Object
    return []
end function
sub FixtureRemoveChildren(children as Object)
end sub
function FixturePlayerCall(name as String,title as String,series as String) as Dynamic
    if name = "CommitVodReturnProgress" then CommitVodReturnProgress(title,series)
    return true
end function
function FixtureRegistryExists(key as String) as Boolean
    return m.data[key]<>invalid
end function
function FixtureRegistryRead(key as String) as String
    return m.data[key]
end function
function FixtureRegistryWrite(key as String,value as String) as Boolean
    m.data[key]=value : m.writes++
    return true
end function
function FixtureRegistryFlush() as Boolean
    return true
end function
function FixtureHistoryRegistry() as Object
    return m.registry
end function
sub ArrangeDetailJourney(direct=false as Boolean)
    m.top.fixtureScope="v1:"+String(64,"a")
    if direct then m.top.fixtureScope=""
    m.top.fixtureProvider=FormatJson(["provider","49920"])
    m.vodMetadataCache=invalid
    m.registry={data:{},writes:0,Exists:FixtureRegistryExists,Read:FixtureRegistryRead,Write:FixtureRegistryWrite,Flush:FixtureRegistryFlush}
    m.player={visible:false,CallFunc:FixturePlayerCall}
    m.vodDetailMode="" : m.vodDetailLoading=false : m.closingPlayer=false
    m.vodDetailOverlay={visible:false,GetChildren:FixtureChildren,RemoveChildren:FixtureRemoveChildren}
    m.content={visible:true} : m.rail={visible:true}
    m.liveCatOverlay={visible:false}
    m.sectionTitle={text:"Películas"}
    m.navIdx=1 : m.navCursor=1 : m.catIdx=0 : m.categories=[]
    SetSection(3)
    owner=m.vodPageRequestOwner : req=owner.CallFunc("FixtureTask")
    req.rawResp=FormatJson({returnCode:0,data:{assetList:[{contentId:"synthetic-title",name:"A title",programType:"movie",type:"1",posterUrl:"https://fixture.invalid/public/movie.png"}],totalSize:1}})
end sub
function Probe() as Boolean
    m.failures=0
    ArrangeDetailJourney()
    check_value("Actual catalog admits one row",true,m.items.Count()=1 and m.items[0].contentId="synthetic-title")
    OpenItem(0)
    owner=m.vodDetailRequestOwner : req=owner.CallFunc("FixtureTask")
    args=ParseJson(req.body).args
    check_value("Real OpenItem starts exact detail request",true,m.vodDetailLoading and args.contentId="synthetic-title" and args.itemType="1")
    req.rawResp=FormatJson({returnCode:0,data:{assetData:{contentId:"synthetic-title",description:"A summary",posterUrl:"https://fixture.invalid/public/movie.png"}}})
    check_value("Detail response admitted under exact identity",true,m.vodDetailData.contentId="synthetic-title" and not m.vodDetailLoading and m.vodDetailRequestOwner=invalid)
    PlayVodDetail()
    check_value("Real Play starts exact native playback handoff",true,m.player.visible and m.player.vodContentId="synthetic-title" and m.player.vodSeriesContentId="" and not m.vodDetailOverlay.visible)
    check_value("Real HistoryAdd stores exact scoped descriptor",true,m.registry.writes=1 and ParseJson(m.registry.data.historyScopedV1)[0].contentId="synthetic-title")
    m.top.vodContentId=m.player.vodContentId : m.top.vodSeriesContentId=m.player.vodSeriesContentId
    m.osdMode="vod" : m.vodSourceInstalled=true : m.vodPlaybackState="PLAYBACK_PLAYING"
    m.rendererVodTitle=m.player.vodContentId : m.rendererVodSeries=m.player.vodSeriesContentId
    m.vodWatchAttemptScope=m.vodPlaybackScope
    m.video={state:"playing",content:{id:"synthetic-title"},position:82}
    m.vodGen=2 : m.audioMenuPlaybackSerial=3 : m.positionHasNoticeEpoch=true : m.videoStateHasNoticeEpoch=true
    progress={contentId:m.player.vodContentId,seriesId:m.player.vodSeriesContentId,generation:2,attempt:3,position:80,duration:120}
    ObserveVodWatchProgress(progress,100)
    progress.position=81 : ObserveVodWatchProgress(progress,101)
    progress.position=82 : ObserveVodWatchProgress(progress,102)
    check_value("Real progress confirms title from handed off player",true,m.vodWatchProgressConfirmed.position=82 and ReadVodWatchPosition("synthetic-title","")=81)
    ClosePlayer()
    check_value("Real ClosePlayer returns to detail and stops player",true,not m.player.visible and m.player.control="stop" and m.vodDetailOverlay.visible)
    check_value("Actual return commits last confirmed progress once",true,ReadVodWatchPosition("synthetic-title","")=82 and m.vodWatchProgressConfirmed=invalid)

    ArrangeDetailJourney()
    OpenItem(0)
    owner=m.vodDetailRequestOwner : req=owner.CallFunc("FixtureTask")
    m.top.fixtureProvider=FormatJson(["other-provider","49920"])
    req.rawResp=FormatJson({returnCode:0,data:{assetData:{contentId:"synthetic-title",description:"Old title"}}})
    check_value("Foreign provider response cannot populate old detail",true,m.vodDetailData=invalid and m.vodDetailRequestOwner=invalid)
    PlayVodDetail()
    check_value("Rejected foreign provider detail cannot start playback or write history",true,not m.player.visible and m.registry.writes=0)

    ArrangeDetailJourney()
    OpenItem(0)
    owner=m.vodDetailRequestOwner : req=owner.CallFunc("FixtureTask")
    m.top.fixtureScope="v1:"+String(64,"b")
    req.rawResp=FormatJson({returnCode:0,data:{assetData:{contentId:"synthetic-title"}}})
    check_value("Retired watch scope cannot populate old detail",true,m.vodDetailData=invalid and m.vodDetailRequestOwner=invalid)
    PlayVodDetail()
    check_value("Rejected old scope detail cannot start playback or write history",true,not m.player.visible and m.registry.writes=0)
    ArrangeDetailJourney()
    OpenItem(0)
    owner=m.vodDetailRequestOwner : req=owner.CallFunc("FixtureTask")
    req.rawResp=FormatJson({returnCode:0,data:{assetData:{contentId:"synthetic-title"}}})
    m.top.fixtureProvider=FormatJson(["other-provider","49920"])
    PlayVodDetail()
    check_value("Previously admitted detail cannot play after technical context changes",true,not m.player.visible and m.registry.writes=0)
    ArrangeDetailJourney()
    OpenItem(0)
    owner=m.vodDetailRequestOwner : req=owner.CallFunc("FixtureTask")
    req.rawResp=FormatJson({returnCode:0,data:{assetData:{contentId:"synthetic-title"}}})
    m.top.fixtureScope="v1:"+String(64,"b")
    StartVodDetailPlayback("start")
    check_value("Late modal start cannot play admitted detail in new scope",true,not m.player.visible and m.registry.writes=0)
    ArrangeDetailJourney(true)
    OpenItem(0)
    owner=m.vodDetailRequestOwner : req=owner.CallFunc("FixtureTask")
    req.rawResp=FormatJson({returnCode:0,data:{assetData:{contentId:"synthetic-title"}}})
    PlayVodDetail()
    check_value("Stable direct provider without local scope plays without history write",true,m.player.visible and m.player.vodContentId="synthetic-title" and m.registry.writes=0)
    if IncludeRetainedTechnicalContext()
        check_value("Direct playback captures technical context independently of persistence scope",true,m.vodPlaybackScope=invalid and m.vodPlaybackCatalogContext=m.top.fixtureProvider)
    end if
    print "FAILURES=";m.failures
    return m.failures=0
end function
sub RenderVodDetail()
end sub
sub ProbeDetailItemCodec(item as Object,episode as Boolean,series as String)
end sub
sub LogVodDetailTrace(trace as Object,data as Dynamic)
end sub
function Hardware_CodecFromMetadata(item as Dynamic) as String
    return ""
end function
function Hardware_CodecSupported(info as Dynamic,codec as String) as Dynamic
    return invalid
end function
function WatchScopeDigest(pair as String) as Dynamic
    return invalid
end function
sub RetireVodDetailPoster()
end sub
sub RetireVodDetailProbe()
end sub
sub RecoveryCancel()
end sub
sub RetireLivePreviewOwner()
end sub
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
function IsCatAdult(cat as Object) as Boolean
    return false
end function
function BuildHomeOverviewRows() as Object
    return []
end function
sub ApplyVodFilter(keep as Boolean)
    m.items=m.rawItems : m.gridState="ready"
end sub
sub MaybeEnterPending()
end sub
sub RefreshFavCategoryLabel()
end sub
function RememberLiveCatalogCacheEntry(cache as Object,order as Object,key as String,rows as Object,limit as Integer,kind as String,now as Integer) as Object
    return order
end function
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
sub RememberVodPageCache(key as Dynamic,now as Integer)
end sub
sub MarkVodCacheRetry(key as Dynamic,page as Dynamic)
end sub
function Api_LicenseGone(err as Dynamic) as Boolean
    return false
end function
function Tern(flag as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
function GRID_COLS() as Integer
    return 5
end function
