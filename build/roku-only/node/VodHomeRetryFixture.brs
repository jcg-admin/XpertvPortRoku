sub PrepareRetryDetail(seriesMode as Boolean)
    PrepareVodFailure()
    m.lastVodPlaybackSeriesMode = seriesMode
    m.lastVodPlaybackItem = {contentId:"same-title", name:"Controlled title"}
    m.player.vodContentId = "same-title"
    m.player.vodSeriesContentId = "old-series"
    if not seriesMode then m.vodDetailMode = "movie"
    m.sectionTitle = {text:"VOD"}
    m.liveCatOverlay = {visible:false}
    m.scope = "v1:" + String(64, "a")
    m.vodDetailViewContext = {scope:m.scope,catalogContext:m.fixtureProvider}
    m.vodPlaybackScope = "prior-owner"
end sub

sub Main()
    m.failures = 0
    PrepareRetryDetail(true)
    ShowVodPlaybackError(false)
    m.vodRetrySnapshot = {position:42}
    check_value("Episode shows the playback retry code", "VOD-002", m.vodErrorCode)
    check_value("OK consumes the episode retry", true, HandleVodErrorKey("OK"))
    check_value("Same episode keeps content, series and column", true, m.player.vodContentId = "same-title" and m.player.vodSeriesContentId = "same-series" and m.player.columnId = 0 and m.vodDetailMode = "episode")
    check_value("Episode retry shows only the player and records one history entry", true, m.player.visible and not m.vodDetailOverlay.visible and not m.content.visible and m.starts.Count() = 1)
    check_value("Retry binds the current watch scope", true, m.vodPlaybackScope = m.scope)
    check_value("Retry transfers and clears its owned snapshot", true, m.player.vodRetryRequest.position = 42 and m.vodRetrySnapshot = invalid)
    PrepareRetryDetail(true)
    ShowVodPlaybackError(true)
    check_value("Unsupported playback keeps the format error code", "VOD-005", m.vodErrorCode)
    HandleVodErrorKey("back")
    check_value("Back keeps the episode detail and focus without replaying", true, m.vodDetailOverlay.visible and m.top.focused and m.starts.Count() = 0)
    PrepareRetryDetail(true)
    ShowVodPlaybackError(false)
    HandleVodErrorKey("right")
    HandleVodErrorKey("OK")
    check_value("Cancel does not replay the failed episode", true, m.vodDetailMode = "" and m.top.focused and m.starts.Count() = 0)
    PrepareRetryDetail(false)
    ShowVodPlaybackError(false)
    check_value("Play consumes the movie retry", true, HandleVodErrorKey("play"))
    check_value("Same movie removes earlier episode context", true, m.player.vodContentId = "same-title" and m.player.vodSeriesContentId = "" and m.player.columnId = 87026 and not m.seriesMode and m.vodDetailMode = "movie" and m.starts.Count() = 1)
    PrepareVodFailure()
    m.scope = "v1:" + String(64, "a")
    m.vodDetailViewContext = {scope:m.scope,catalogContext:m.fixtureProvider}
    m.vodPlaybackScope = m.scope
    m.player.requestGeneration = 3
    m.player.stateGeneration = 3
    m.player.lastErrorDetail = "vod_timeout_portal"
    NotifyOwnedPlayer({GetData:ReadState, data:"error"})
    check_value("Owned terminal error retains scope before ClosePlayer clears it", "VOD-002:source_timeout",GetRecentVodDiagnostic())
    check_value("ClosePlayer still retires its playback scope",invalid,m.vodPlaybackScope)
    m.player.visible = true
    m.vodErrorActive = false
    m.player.requestGeneration = 4
    m.player.stateGeneration = 3
    m.vodPlaybackScope = m.scope
    m.player.lastErrorDetail = "vod_timeout_startup"
    NotifyOwnedPlayer({GetData:ReadState,data:"error"})
    check_value("Retired generation cannot replace the last scoped error", "VOD-002:source_timeout",GetRecentVodDiagnostic())
    if IncludePlaybackHistoryArt() then CheckPlaybackHistoryArt()
    if IncludeRetryContext() then CheckRetryContext()
    print "FAILURES="; m.failures
end sub

sub CloseVodDetail()
    m.vodDetailMode = ""
    m.vodDetailOverlay.visible = false
    m.top.SetFocus(true)
end sub

function VodCodecKey(item as Object) as String
    return item.contentId
end function

function ImageUrlsForItem(item as Object) as Object
    if item <> invalid and item.posterUrl <> invalid then return [item.posterUrl]
    return []
end function

function ExpandPosterFallbacks(urls as Object) as Object
    return urls
end function

sub HistoryAdd(item as Object, kind as String)
    m.starts.Push({title:item.contentId, kind:kind, historyItem:item})
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

sub RetireVodDetailPoster()
end sub

' Boundary double for the verified provider context; real UI imports WatchPersistenceContext.
function CurrentWatchScope() as Dynamic
    return m.scope
end function


sub CheckPlaybackHistoryArt()
    PrepareRetryDetail(false)
    it={contentId:"same-title",name:"Controlled title"}
    m.vodDetailItem=it
    m.vodDetailData={contentId:"same-title",posterUrl:"https://fixture.invalid/owned.jpg"}
    StartVodPlayback(it,false,"")
    stored=m.starts[0].historyItem
    check_value("Matching detail artwork is handed to history as a candidate",true,stored.posterList<>invalid and stored.posterList.Count()=1 and stored.posterList[0].fileUrl="https://fixture.invalid/owned.jpg")
    check_value("Artwork enrichment never modifies the original catalog row",invalid,it.posterList)
    check_value("Playback history is bound to its captured verified scope",m.scope,stored._historyScope)
    PrepareRetryDetail(false)
    it={contentId:"same-title",name:"Controlled title"}
    m.vodDetailItem=it
    m.vodDetailData={contentId:"different-title",posterUrl:"https://fixture.invalid/foreign.jpg"}
    StartVodPlayback(it,false,"")
    stored=m.starts[0].historyItem
    check_value("Contradictory detail identity is not handed to history",invalid,stored.posterList)
    PrepareRetryDetail(false)
    it={contentId:"same-title",name:"Controlled title"}
    m.vodDetailItem=it
    m.vodDetailData={contentId:{foreign:true},posterUrl:"https://fixture.invalid/malformed.jpg"}
    StartVodPlayback(it,false,"")
    check_value("Malformed detail identity cannot enrich history",invalid,m.starts[0].historyItem.posterList)
    PrepareRetryDetail(false)
    it={contentId:"same-title",name:"Controlled title"}
    m.vodDetailItem=it
    m.vodDetailData={contentId:"same-title",_historyScope:"v1:"+String(64,"b"),posterUrl:"https://fixture.invalid/foreign.jpg"}
    StartVodPlayback(it,false,"")
    check_value("Foreign explicit detail scope cannot enrich history",invalid,m.starts[0].historyItem.posterList)
end sub

sub CheckRetryContext()
    for each kind in ["provider","scope","retired","missing"]
        PrepareRetryDetail(false)
        ' Reproductor propietario real: iniciar, recibir terminal y renderizar error.
        StartVodPlayback(m.lastVodPlaybackItem,false,"")
        m.starts=[]
        m.player.state="error"
        NotifyOwnedPlayer({GetData:ReadState,data:"error"})
        if kind="provider" then m.fixtureProvider="replacement"
        if kind="scope" then m.scope="v1:"+String(64,"b")
        if kind="retired" then m.vodDetailContextRetired=true
        if kind="missing" then m.vodDetailViewContext=invalid
        HandleVodErrorKey("OK")
        check_value("Terminal retry rejects "+kind+" origin",true,not m.player.visible and m.starts.Count()=0 and m.vodRetrySnapshot=invalid and not m.vodErrorActive)
    end for
    for each kind in ["scoped","direct"]
        PrepareRetryDetail(false)
        if kind="direct"
            m.scope=invalid
            m.vodDetailViewContext={scope:invalid,catalogContext:m.fixtureProvider}
        end if
        StartVodPlayback(m.lastVodPlaybackItem,false,"")
        m.starts=[]
        m.player.state="error"
        NotifyOwnedPlayer({GetData:ReadState,data:"error"})
        HandleVodErrorKey("OK")
        check_value("Stable "+kind+" terminal retry preserves selected title",true,m.player.visible and m.player.vodContentId="same-title" and m.starts.Count()=1)
    end for
end sub
