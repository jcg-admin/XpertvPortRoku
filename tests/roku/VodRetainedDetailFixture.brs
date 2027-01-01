function CurrentWatchScope() as Dynamic
    return m.fixtureScope
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.fixtureCatalogContext
end function
function FixtureTimer() as Object
    return {id:"timer",control:"",ObserveField:ObserveTimer,UnobserveField:UnobserveTimer,IsSameNode:SameNode}
end function
function ObserveTimer(field as String, callback as String) as Boolean
    return true
end function
sub UnobserveTimer(field as String)
    m.retired = true
end sub
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Dynamic
    return m.data
end function
function PlayerCall(name as String, title = "" as Dynamic, series = "" as Dynamic) as Dynamic
    if name = "HandleVodControlKey" then return m.osdConsumes = true
    if name = "RequestVodRetainedPause"
        m.requests++
        if m.admit <> true then return false
        m.vodRetainedPauseStatus = "pending"
        return true
    end if
    if name = "CanPresentVodRetainedPause" then return m.confirmed = true and title = m.vodContentId and series = m.vodSeriesContentId
    if name = "PresentVodRetainedViewport"
        if m.miniAdmit <> true then return invalid
        m.displayMode = "vod-mini"
        return [104,92,400,225]
    end if
    if name = "RestoreVodRetainedViewport"
        if m.displayMode <> "vod-mini" or m.miniRestoreDenied = true then return false
        m.displayMode = "fullscreen"
        m.restores++
        return true
    end if
    if name = "ResumeVodRetainedPause"
        if m.confirmed <> true or not m.visible or title <> m.vodContentId or series <> m.vodSeriesContentId then return false
        m.resumes++
        m.resumeMode = m.displayMode
        m.vodRetainedPauseStatus = "idle"
        return true
    end if
    if name = "CommitVodReturnProgress" then m.commits++
    return false
end function
sub RecoveryCancel()
end sub
function IsCatAdult(cat as Object) as Boolean
    return false
end function
sub RenderGrid()
end sub
sub RenderVodDetail()
    m.renders++
end sub
sub SetFocus(value as Boolean)
    m.focus = value
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function IsVodSection(value as String) as Boolean
    return value = "movies"
end function
function IsLiveSection(value as String) as Boolean
    return value = "vivo"
end function
sub ReturnToVodSeriesDetail()
    m.returnedToSeries = true
end sub
function Hardware_CodecFromMetadata(item as Object) as String
    return ""
end function
function Hardware_CodecSupported(info as Dynamic, codec as String) as Dynamic
    return invalid
end function
sub StartVodDetailPlayback(choice as String)
    m.newStarts++
end sub
sub ArrangeDetail()
    m.fixtureScope = "account-a"
    m.vodPlaybackScope = m.fixtureScope
    m.fixtureCatalogContext="provider-a"
    m.vodPlaybackCatalogContext=m.fixtureCatalogContext
    m.vodDetailViewContext={scope:m.fixtureScope,catalogContext:m.fixtureCatalogContext}
    m.vodDetailContextRetired=false
    m.player = {id:"player",visible:true,control:"",vodContentId:"episode",vodSeriesContentId:"season",CallFunc:PlayerCall,IsSameNode:SameNode,admit:true,requests:0,resumes:0,commits:0,vodRetainedPauseStatus:"idle"}
    m.player.displayMode = "fullscreen"
    m.player.restores = 0
    m.returnedToSeries = false
    m.lastVodPlaybackItem = {contentId:"episode"}
    m.lastVodPlaybackSeriesMode = true
    m.lastVodPlaybackSeriesId = "season"
    m.vodDetailItem = {contentId:"episode"}
    m.vodDetailMode = "episode"
    m.vodEpisodeParentId = "season"
    m.vodDetailOverlay = {visible:false,GetChildren:DetailChildren,RemoveChildren:RemoveDetailChildren}
    m.content = {visible:false}
    m.rail = {visible:false}
    m.liveCatOverlay = {}
    m.categories = []
    m.catIdx = 0
    m.top = {SetFocus:SetFocus}
    m.NAV = [{id:"movies"}]
    m.navIdx = 0
    m.renders = 0
    m.newStarts = 0
    m.closingPlayer = false
    m.vodRetainedDetail = invalid
    m.vodRetainedPauseTimer = invalid
    m.vodRetainedPauseObserver = true
end sub
sub ConfirmDetail()
    m.player.confirmed = true
    m.player.vodRetainedPauseStatus = "paused"
    OnVodRetainedPauseStatus({node:m.player,data:"paused",GetRoSGNode:EventNode,GetData:EventData})
end sub
sub Main()
    m.failures = 0
    ArrangeDetail()
    m.player.osdConsumes = true
    check_value("OSD Back remains first owner", true, HandleRemoteKey("back") and m.player.visible and m.player.requests = 0)
    m.player.osdConsumes = false
    HandleRemoteKey("back")
    check_value("Back requests pause once without hiding video", true, m.player.requests = 1 and m.player.visible and m.player.control <> "stop")
    HandleRemoteKey("back")
    check_value("Repeated Back cannot stop or duplicate pending pause", true, m.player.requests = 1 and m.player.visible and m.player.control <> "stop")
    foreign = {id:"old",IsSameNode:SameNode}
    OnVodRetainedPauseStatus({node:foreign,data:"paused",GetRoSGNode:EventNode,GetData:EventData})
    check_value("Foreign notice cannot hide renderer", true, m.player.visible and not m.vodDetailOverlay.visible)
    ConfirmDetail()
    check_value("Only confirmed pause reveals originating detail", true, not m.player.visible and m.vodDetailOverlay.visible and m.player.control <> "stop" and m.renders = 1)
    HandleRemoteKey("OK")
    check_value("Explicit resume restores visible same renderer first", true, m.player.visible and m.player.resumes = 1 and m.newStarts = 0 and not m.vodDetailOverlay.visible)
    ArrangeDetail()
    HandleRemoteKey("back")
    timer = m.vodRetainedPauseTimer
    pending = timer <> invalid and m.player.visible
    if timer <> invalid then OnVodRetainedPauseTimeout({node:timer,GetRoSGNode:EventNode})
    check_value("Pause timeout stops and restores detail without retention", true, pending and m.player.control = "stop" and not m.player.visible and m.vodDetailOverlay.visible and m.vodRetainedDetail = invalid)
    ArrangeDetail()
    HandleRemoteKey("back")
    ConfirmDetail()
    confirmed = m.vodRetainedDetail <> invalid and m.player.control <> "stop" and not m.player.visible
    m.player.vodRetainedPauseStatus = "idle"
    OnVodRetainedPauseStatus({node:m.player,data:"idle",GetRoSGNode:EventNode,GetData:EventData})
    check_value("Unexpected loss of pause stops hidden playback", true, confirmed and m.player.control = "stop" and m.vodRetainedDetail = invalid)
    ArrangeDetail()
    HandleRemoteKey("back")
    ConfirmDetail()
    confirmed = m.vodRetainedDetail <> invalid and m.player.control <> "stop" and not m.player.visible
    ClosePlayer()
    check_value("Leaving retained detail commits and stops exactly once", true, confirmed and m.player.control = "stop" and m.player.commits = 1 and m.vodRetainedDetail = invalid)
    ArrangeDetail()
    m.player.admit = false
    HandleRemoteKey("back")
    check_value("Unadmitted pause keeps old explicit STOP fallback", true, m.player.control = "stop" and m.vodRetainedDetail = invalid)
    ArrangeDetail()
    m.vodEpisodeParentId = "other"
    HandleRemoteKey("back")
    check_value("Same episode ID in another season cannot retain renderer", true, m.player.requests = 0 and m.player.control = "stop")
    ArrangeDetail()
    HandleRemoteKey("back")
    m.fixtureScope = "account-b"
    ConfirmDetail()
    check_value("Account replacement rejects late pause despite same IDs", true, m.player.control = "stop" and m.vodRetainedDetail = invalid)
    ArrangeDetail()
    HandleRemoteKey("back")
    ConfirmDetail()
    m.fixtureScope = invalid
    check_value("Logout rejects retained resume despite same IDs", false, ResumeRetainedVodDetail())
    ArrangeDetail()
    m.player.miniAdmit = true
    HandleRemoteKey("back")
    ConfirmDetail()
    check_value("Confirmed retained renderer is visible through mini detail aperture", true, m.player.visible and m.player.displayMode = "vod-mini" and m.vodDetailOverlay.visible and m.vodRetainedDetail.previewRect[2] = 400)
    HandleRemoteKey("left")
    check_value("Mini keeps keys in detail instead of transport", true, m.player.transport = invalid and m.player.resumes = 0)
    HandleRemoteKey("OK")
    check_value("Mini resume restores fullscreen before same renderer resumes", true, m.player.restores = 1 and m.player.resumeMode = "fullscreen" and m.player.resumes = 1 and m.newStarts = 0)
    ArrangeDetail()
    m.player.miniAdmit = true
    HandleRemoteKey("back")
    ConfirmDetail()
    m.player.miniRestoreDenied = true
    check_value("Denied viewport restore stops instead of hidden resume", true, not ResumeRetainedVodDetail() and m.player.control = "stop" and m.player.resumes = 0)
    ArrangeDetail()
    m.player.miniAdmit = true
    HandleRemoteKey("back")
    ConfirmDetail()
    HandleRemoteKey("back")
    check_value("Back from mini goes to owning detail route", true, m.returnedToSeries and m.player.resumes = 0)
    ArrangeDetail()
    m.fixtureScope=invalid : m.vodPlaybackScope=invalid : m.vodDetailViewContext.scope=invalid
    m.player.miniAdmit=true
    HandleRemoteKey("back")
    pending = m.vodRetainedDetail<>invalid and m.player.requests=1 and m.player.control<>"stop"
    if pending then ConfirmDetail()
    if m.vodRetainedDetail<>invalid then HandleRemoteKey("OK")
    check_value("Direct technical context returns and resumes without local scope",true,pending and m.player.resumes=1 and m.newStarts=0 and m.player.restores=1)
    ArrangeDetail()
    HandleRemoteKey("back")
    m.fixtureCatalogContext="provider-b"
    ConfirmDetail()
    check_value("Same scope and title cannot display a retired technical-context pause",true,m.vodRetainedDetail=invalid and m.player.control="stop" and not m.player.visible)
    ArrangeDetail()
    HandleRemoteKey("back")
    ConfirmDetail()
    m.fixtureCatalogContext="provider-b"
    check_value("Same scope and title cannot resume after technical-context replacement",true,not ResumeRetainedVodDetail() and m.player.resumes=0 and m.player.control="stop")
    ArrangeDetail()
    m.vodPlaybackCatalogContext=invalid
    HandleRemoteKey("back")
    check_value("Missing playback context cannot request retention",true,m.player.requests=0 and m.player.control="stop")
    ArrangeDetail()
    HandleRemoteKey("back")
    m.fixtureCatalogContext="provider-b"
    ConfirmDetail()
    check_value("Retired pause response also closes the obsolete detail",true,m.vodDetailMode="" and not m.vodDetailOverlay.visible and m.content.visible and m.player.control="stop" and m.player.commits=0)
    ArrangeDetail()
    HandleRemoteKey("back")
    m.fixtureCatalogContext="provider-b"
    HandleRemoteKey("back")
    check_value("Retired pending context closes detail before another key",true,m.vodDetailMode="" and not m.vodDetailOverlay.visible and m.content.visible and m.player.control="stop" and m.player.commits=0)
    ArrangeDetail()
    HandleRemoteKey("back")
    ConfirmDetail()
    m.fixtureCatalogContext="provider-b"
    HandleRemoteKey("left")
    check_value("Retired paused context closes detail before navigation",true,m.vodDetailMode="" and not m.vodDetailOverlay.visible and m.content.visible and m.player.control="stop" and m.player.commits=0)
    ArrangeDetail()
    HandleRemoteKey("back")
    timer=m.vodRetainedPauseTimer
    m.fixtureCatalogContext="provider-b"
    OnVodRetainedPauseTimeout({node:timer,GetRoSGNode:EventNode})
    check_value("Retired pause timeout does not restore an obsolete detail",true,m.vodDetailMode="" and not m.vodDetailOverlay.visible and m.content.visible and m.player.control="stop" and m.player.commits=0)
    ArrangeDetail()
    HandleRemoteKey("back")
    ConfirmDetail()
    m.fixtureCatalogContext="provider-b"
    resumed=ResumeRetainedVodDetail()
    check_value("Retired explicit resume closes obsolete detail without restart",true,not resumed and m.vodDetailMode="" and not m.vodDetailOverlay.visible and m.player.resumes=0 and m.newStarts=0 and m.player.commits=0)
    if IncludeRetainedStateOrder() then CheckRetainedStateOrder()
    print "FAILURES=";m.failures
end sub

function DetailChildren(count as Integer, start as Integer) as Object
    return []
end function
sub RemoveDetailChildren(children as Object)
end sub
sub RetireVodDetailPoster()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailTask()
end sub
sub RetireVodDetailProbe()
end sub

sub CheckRetainedStateOrder()
    ArrangeDetail()
    m.player.miniAdmit=true
    HandleRemoteKey("back")
    ConfirmDetail()
    m.fixtureCatalogContext="provider-b"
    m.player.confirmed=false
    m.player.state="paused"
    OnPlayerState({node:m.player,data:"paused",GetRoSGNode:EventNode,GetData:EventData})
    m.player.vodRetainedPauseStatus="idle"
    OnVodRetainedPauseStatus({node:m.player,data:"idle",GetRoSGNode:EventNode,GetData:EventData})
    check_value("Player state first after context retirement closes obsolete detail without commit",true,m.vodRetainedDetail=invalid and m.vodDetailMode="" and not m.vodDetailOverlay.visible and m.content.visible and m.player.control="stop" and m.player.commits=0)
    ArrangeDetail()
    m.player.miniAdmit=true
    HandleRemoteKey("back")
    ConfirmDetail()
    m.player.confirmed=false
    m.player.state="error"
    OnPlayerState({node:m.player,data:"error",GetRoSGNode:EventNode,GetData:EventData})
    check_value("Same-context state loss still stops mini and restores owned detail",true,m.vodRetainedDetail=invalid and m.vodDetailMode="episode" and m.vodDetailOverlay.visible and m.player.control="stop" and m.player.commits=1)
end sub
