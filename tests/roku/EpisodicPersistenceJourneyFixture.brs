' Dobles de transporte, UI, renderer y registro. Los consumidores de
' búsqueda, detalle, reproducción, navegación e historial son productivos.
function IncludeSearchComposite() as Boolean
    return true
end function
function IncludeArtworkChain() as Boolean
    return false
end function
function JourneyRegistry() as Object
    return m.registry
end function
function JourneyExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function JourneyRead(key as String) as String
    return m.data[key]
end function
function JourneyWrite(key as String, value as String) as Boolean
    m.data[key] = value
    return true
end function
function JourneyFlush() as Boolean
    return true
end function
function JourneyDelete(key as String) as Boolean
    m.data.Delete(key)
    return true
end function
function JourneyClock() as Integer
    return m.clock
end function
function JourneyPlayerCall(method as String, title as String, series as String) as Dynamic
    if method = "CommitVodReturnProgress"
        ' Frontera CallFunc: se ejecuta la implementación productiva con
        ' el estado del renderer anterior, antes de sustituir el título.
        CommitVodReturnProgress(title,series)
    end if
    return true
end function
sub RetireHomeVodNearEndNotice()
end sub
sub RetireVodEpisodeSeasonRequest()
end sub
sub RetireEpisodePosterArtwork()
end sub
sub ClosePlayer(restoreFocus = true as Boolean)
    m.player.visible = false
end sub
function ResumeRetainedVodDetail() as Boolean
    return false
end function
function IsCurrentHomeContinueItem(it as Object) as Boolean
    return false
end function
function IsCurrentHomeRecentItem(it as Object) as Boolean
    return false
end function
function OfferVodResumeChoice(id as String, seriesId as String) as Dynamic
    return false
end function
function VodCodecKey(it as Object) as String
    return ""
end function
function ImageUrlsForItem(it as Object) as Object
    return []
end function
function ExpandPosterFallbacks(urls as Object) as Object
    return urls
end function
function BuildRetainedSeasonRows(id as String, seriesId as String) as Object
    return []
end function
function StartVodEpisodeSeasonRequest(request as Object, target as Object, automatic as Boolean) as Boolean
    return false
end function
sub ReserveWatchStorageGuard()
end sub
function IsCatAdult(cat as Object) as Boolean
    return false
end function
sub ClearRetiredSearchView()
    m.searchTask = invalid
end sub
sub ArrangeRenderer()
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video = {state:"playing",content:{},duration:120}
    m.positionHasNoticeEpoch = true
    m.videoStateHasNoticeEpoch = true
    m.rendererVodTitle = m.player.vodContentId
    m.rendererVodSeries = m.player.vodSeriesContentId
    m.top.vodContentId = m.rendererVodTitle
    m.top.vodSeriesContentId = m.rendererVodSeries
    m.top.episodeNavigation = m.player.episodeNavigation
    m.vodWatchAttemptScope = CurrentWatchScope()
    m.vodGen = m.player.episodeNavigation.epoch
    m.audioMenuPlaybackSerial = m.vodGen
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    m.vodWatchReturned = invalid
    m.player.state = "playing"
end sub
sub ConfirmSamples(start as Integer)
    p = {contentId:m.rendererVodTitle,seriesId:m.rendererVodSeries,generation:m.vodGen,attempt:m.audioMenuPlaybackSerial,position:start,duration:120}
    ObserveVodWatchProgress(p,100)
    p.position = start + 1
    ObserveVodWatchProgress(p,101)
    p.position = start + 2
    ObserveVodWatchProgress(p,102)
end sub
sub Main()
    m.failures = 0
    m.testScope = "v1:" + String(64,"a")
    m.clock = 103
    m.fixtureProviderConfig = {kv:"base"}
    m.requests = [] : m.compositeRequests = []
    m.registry = {data:{},Exists:JourneyExists,Read:JourneyRead,Write:JourneyWrite,Flush:JourneyFlush,Delete:JourneyDelete}
    m.NAV = [{id:"search"}] : m.navIdx = 0 : m.region = "grid"
    m.catIdx = 0 : m.gridIdx = 0 : m.sectionTitle = {text:""}
    m.vodFilter = "all" : m.rawItems = [] : m.items = []
    m.player = {visible:false,CallFunc:JourneyPlayerCall}
    m.episodeActionObserved = true
    m.top = {SetFocus:SetFocus,visible:true}
    m.content = {visible:true} : m.rail = {visible:true} : m.liveCatOverlay = {}
    m.vodDetailOverlay = {visible:false,GetChildren:Children,RemoveChildren:RemoveChildren}
    RunSearch("fixture query")
    OnSearchResp(Reply(m.searchTask,{resourceResult:{resourceList:[]},seriesResult:{seriesList:[{contentId:"root",title:"Fixture series"}]}}))
    check_value("Search retains exact series identity",true,m.items.Count()=1 and m.items[0]._searchResultKind="seriesList")
    Select_()
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"root",simpleProgramList:[{contentId:"first",seasonNumber:1,seriesNumber:1,name:"First"},{contentId:"second",seasonNumber:1,seriesNumber:2,name:"Second"}],sameSeasonSeriesList:[{contentId:"season",seasonNumber:1}]}}))
    HandleVodDetailKey("OK")
    HandleVodDetailKey("OK")
    check_value("Detail admits exact chapter and season",true,m.vodDetailMode="episode" and m.vodDetailItem.contentId="first" and m.vodEpisodeParentId="season")
    StartVodDetailPlayback("start")
    check_value("Playback receives exact episode parent and next identity",true,m.player.vodContentId="first" and m.player.vodSeriesContentId="season" and m.player.episodeNavigation.nextId="second")
    ArrangeRenderer()
    ConfirmSamples(40)
    check_value("Only confirmed advance is initially stored",41,ReadVodWatchPosition("first","season"))
    request={epoch:m.player.episodeNavigation.epoch,contentId:"first",seriesId:"season",direction:"next",targetId:"second",targetSeriesId:"season"}
    wrong={epoch:request.epoch,contentId:"first",seriesId:"wrong",direction:"next",targetId:"second",targetSeriesId:"season"}
    check_value("Wrong parent cannot launch successor",false,ApplyVodEpisodeNavigation(wrong,false))
    accepted=ApplyVodEpisodeNavigation(request,false)
    check_value("Previous episode return persists last confirmed position",42,ReadVodWatchPosition("first","season"))
    check_value("Next starts the admitted successor with same season",true,accepted and m.player.vodContentId="second" and m.player.vodSeriesContentId="season")
    check_value("Same action cannot be replayed on successor",false,ApplyVodEpisodeNavigation(request,false))
    ArrangeRenderer()
    ConfirmSamples(60)
    CommitVodReturnProgress("second","season")
    ' Simular cierre y reinicio: sólo se conservan bytes serializados y scope.
    raw = {watchProgress:m.registry.data.watchProgress,historyScopedV1:m.registry.data.historyScopedV1}
    m.registry = {data:raw,Exists:JourneyExists,Read:JourneyRead,Write:JourneyWrite,Flush:JourneyFlush,Delete:JourneyDelete}
    m.vodWatchProgressConfirmed=invalid : m.vodWatchProgressSample=invalid
    m.historyStorageRecovery=invalid
    rows=HistoryItems()
    check_value("Restart history preserves both episode parents",true,rows.Count()=2 and rows[0].contentId="second" and rows[0]._historySeriesContentId="season" and rows[1].contentId="first" and rows[1]._historySeriesContentId="season")
    resume={mode:"resume",scope:m.testScope,contentId:"second",seriesId:"season",position:62}
    check_value("Restart resolves exact persisted successor resume",62,ResolveExplicitVodResume(resume,"second","season"))
    m.NAV=[{id:"history"}] : m.navIdx=0 : m.region="grid"
    m.seriesMode=false : m.player.visible=false
    m.vodDetailItem=invalid : m.vodDetailMode=""
    m.items=rows : m.gridIdx=0
    Select_()
    if m.vodDetailRequestOwner <> invalid then OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"second",name:"Second"}}))
    check_value("History opens the second episode without starting it",true,m.vodDetailItem.contentId="second" and not m.player.visible)
    StartVodDetailPlayback("resume",resume)
    check_value("History resume passes the exact persisted parent and request",true,m.player.visible and m.player.vodContentId="second" and m.player.vodSeriesContentId="season" and m.player.vodRetryRequest.position=62)
    owner=m.vodResumeSeasonRequest.owner
    ticket=owner.CallFunc("GetDetailRequest")
    check_value("History resume hydrates only its exact season",true,ticket.contentId="season" and ticket.itemType="0" and m.player.episodeNavigation.resumeState="loading")
    OnVodResumeSeasonResponse(Reply(owner,{assetData:{contentId:"season",simpleProgramList:[{contentId:"first",seriesNumber:1},{contentId:"second",seriesNumber:2},{contentId:"third",seriesNumber:3}]}}))
    check_value("Hydration retires transport and offers only admitted next without autoplay",true,m.vodResumeSeasonRequest=invalid and owner.control="STOP" and m.player.episodeNavigation.nextId="third" and m.player.vodContentId="second")
    RetireVodResumeSeason()
    OnVodResumeSeasonResponse(Reply(owner,{assetData:{contentId:"season",simpleProgramList:[{contentId:"second"},{contentId:"foreign"}]}}))
    check_value("Retired hydration cannot restore navigation or alter playback",true,m.player.episodeNavigation.nextId=invalid and m.player.vodContentId="second")
    m.testScope="v1:"+String(64,"b")
    check_value("Another local context cannot read history or resume",true,HistoryItems().Count()=0 and ResolveExplicitVodResume(resume,"second","season")=0)
    if IncludeBoundaryJourney() then CheckBoundaryJourney(resume)
    print "FAILURES=";m.failures
end sub

function JourneyScene() as Object
    return m.scene
end function

function JourneySeasonDialog() as Object
    return {serial:-1,IsSameNode:SameTask,ObserveField:ObserveTask,UnobserveField:UnobserveTask,close:false,wasClosed:false}
end function

function VodNextEpisodeMode() as String
    return "ask"
end function

sub CheckBoundaryJourney(resume as Object)
    ' Las mismas filas y bytes del recorrido anterior se vuelven a abrir.
    m.testScope=resume.scope
    m.NAV=[{id:"history"}] : m.navIdx=0 : m.region="grid"
    m.seriesMode=false : m.player.visible=false
    m.vodDetailItem=invalid : m.vodDetailMode=""
    m.items=HistoryItems() : m.gridIdx=0
    m.top.GetScene=JourneyScene : m.top.scene={dialog:invalid}
    Select_()
    if m.vodDetailRequestOwner <> invalid then OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"second",name:"Second"}}))
    StartVodDetailPlayback("resume",resume)
    owner=m.vodResumeSeasonRequest.owner
    data={assetData:{contentId:"season",seasonNumber:1,simpleProgramList:[{contentId:"first",episodeNumber:1},{contentId:"second",episodeNumber:2}],sameSeasonSeriesList:[{contentId:"season",seasonNumber:1},{contentId:"season-two",seasonNumber:2}]}}
    OnVodResumeSeasonResponse(Reply(owner,data))
    check_value("Reopened last episode admits consecutive season without autoplay",true,m.player.vodContentId="second" and m.player.episodeNavigation.nextPending=true and m.player.episodeNavigation.nextSeriesId="season-two")
    ArrangeRenderer()
    m.vodWatchProgressLastWrite=invalid
    ConfirmSamples(70)
    request={epoch:m.player.episodeNavigation.epoch,contentId:"second",seriesId:"season",targetId:"",targetSeriesId:"season-two",pending:true,direction:"next"}
    wrong={epoch:request.epoch,contentId:"second",seriesId:"season",targetId:"",targetSeriesId:"foreign",pending:true,direction:"next"}
    check_value("Unrelated season cannot dispatch a boundary request",true,not ApplyVodEpisodeNavigation(wrong,false) and m.vodEpisodeSeasonRequest=invalid)
    check_value("Boundary requires explicit selection of admitted season",true,ApplyVodEpisodeNavigation(request,false) and m.vodEpisodeSeasonRequest<>invalid and m.compositeRequests.Peek().args.contentId="season-two" and m.player.vodContentId="second")
    boundary=m.vodEpisodeSeasonRequest.task
    foreign={serial:boundary.serial+999,IsSameNode:SameTask}
    payload={assetData:{contentId:"season-two",seasonNumber:2,simpleProgramList:[{contentId:"next-chapter",episodeNumber:1,seriesContentId:"season-two"}]}}
    OnVodEpisodeSeasonResponse(Reply(foreign,payload))
    check_value("Foreign owner cannot consume an outstanding boundary request",true,m.vodEpisodeSeasonRequest.task.IsSameNode(boundary) and boundary.control="RUN" and m.player.vodContentId="second")
    OnVodEpisodeSeasonResponse(Reply(boundary,{assetData:{contentId:"wrong",seasonNumber:2,simpleProgramList:[{contentId:"next-chapter",episodeNumber:1}]}}))
    check_value("Contradictory season retires without changing current playback",true,m.vodEpisodeSeasonRequest=invalid and boundary.control="STOP" and m.player.vodContentId="second" and ReadVodWatchPosition("second","season")=71)
    m.top.scene.dialog=invalid
    ApplyVodEpisodeNavigation(request,false)
    nextOwner=m.vodEpisodeSeasonRequest.task
    OnVodEpisodeSeasonResponse(Reply(boundary,payload))
    OnVodEpisodeSeasonResponse(Reply(nextOwner,payload))
    check_value("Valid retry starts exact next season and retires transport",true,nextOwner.control="STOP" and m.player.vodContentId="next-chapter" and m.player.vodSeriesContentId="season-two" and m.vodEpisodeSeasonRequest=invalid)
    check_value("Boundary transition persists confirmed predecessor progress",72,ReadVodWatchPosition("second","season"))
    ' Una lectura nueva del registro verifica ambas identidades de temporada.
    raw={watchProgress:m.registry.data.watchProgress,historyScopedV1:m.registry.data.historyScopedV1}
    m.registry={data:raw,Exists:JourneyExists,Read:JourneyRead,Write:JourneyWrite,Flush:JourneyFlush,Delete:JourneyDelete}
    m.historyStorageRecovery=invalid
    rows=HistoryItems()
    check_value("A new history read retains predecessor and successor season identities",true,rows.Count()=3 and rows[0].contentId="next-chapter" and rows[0]._historySeriesContentId="season-two" and rows[1].contentId="second" and rows[1]._historySeriesContentId="season")
end sub
