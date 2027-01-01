function CurrentWatchScope() as Dynamic
    return "local"
end function
function CurrentPortalCatalogContext() as Dynamic
    return "provider-a"
end function
function SameMenuRenderer(other as Object) as Boolean
    return m.identity = other.identity
end function
sub RenderPlayerMenu()
    m.redraws++
end sub
function ClosePlayerMenu() as Boolean
    m.menuOpen = false
    return true
end function
function FindEpisodeList() as Integer
    rows = BuildPlayerMenuRows()
    for i = 0 to rows.Count()-1
        if rows[i].id = "episodeList" then return i
    end for
    return -1
end function
sub ArrangeMenu()
    m.audio = []
    m.menuMode = "vod" : m.osdMode = "vod"
    m.top = {displayMode:"fullscreen",vodContentId:"episode",vodSeriesContentId:"season",episodeNavigation:{epoch:7,contentId:"episode",seriesId:"season",listAvailable:true}}
    m.screenModeIdx = 0 : m.subSizeIdx = 0 : m.subOffset = 2.0
    m.video = {state:"playing",identity:1,IsSameNode:SameMenuRenderer,content:{},playbackNoticeEpoch:4}
    m.vodSourceInstalled = true : m.vodWatchAttemptScope = "local" : m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodPlaybackCatalogContext="provider-a"
    m.videoStateHasNoticeEpoch = true : m.rendererVodTitle = "episode" : m.rendererVodSeries = "season"
    m.vodGen = 2 : m.audioMenuPlaybackSerial = 3
    m.vodRetainedPause = invalid : m.playingBridge = false
    m.menuOpen = true : m.menuSubMode = "" : m.redraws = 0
end sub
sub Main()
    m.failures = 0
    ArrangeMenu()
    check_value("Only eligible current season advertises episode list", true, FindEpisodeList() >= 0)
    m.top.episodeNavigation.listAvailable = false
    check_value("No confirmed catalog list means no action", -1, FindEpisodeList())
    m.top.episodeNavigation.listAvailable = true : m.video.state = "paused"
    check_value("No synthetic pause confirmation for already paused renderer", -1, FindEpisodeList())
    m.video.state = "playing" : m.playingBridge = true
    check_value("Bridge-relative renderer does not advertise retained list", -1, FindEpisodeList())
    ArrangeMenu()
    m.menuRows = BuildPlayerMenuRows() : m.menuCursor = FindEpisodeList()
    if m.menuCursor >= 0 then HandleMenuKey("OK")
    accepted = m.top.episodeAction
    check_value("Explicit OK emits exact list owner without seeking or playing", true, accepted <> invalid and accepted.direction = "list" and accepted.epoch = 7 and accepted.contentId = "episode" and accepted.seriesId = "season" and accepted.generation = 2 and accepted.attempt = 3 and accepted.rendererEpoch = 4 and not m.menuOpen)
    ArrangeMenu()
    m.menuRows = BuildPlayerMenuRows() : m.menuCursor = FindEpisodeList()
    m.top.episodeNavigation.epoch = 8
    if m.menuCursor >= 0 then HandleMenuKey("OK")
    check_value("Changed menu generation cannot consume previous list row", invalid, m.top.episodeAction)
    if accepted <> invalid
        ArrangeMenu()
        m.audioMenuPlaybackSerial = 4
        check_value("Same title successor attempt cannot accept retired list pause", false, RequestVodRetainedPause("episode","season",accepted))
        check_value("Retired list request never issues a pause", invalid,m.vodRetainedPause)
    end if
    print "FAILURES=";m.failures
end sub
