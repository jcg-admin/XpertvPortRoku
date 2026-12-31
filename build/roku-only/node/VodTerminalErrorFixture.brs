function ReadPlayerSender() as Object
    return m.sender
end function
function SamePlayer(node as Object) as Boolean
    return m.probeIdentity = node.probeIdentity
end function
sub NotifyOwnedPlayer(event as Object)
    event.sender = m.player
    event.GetRoSGNode = ReadPlayerSender
    OnPlayerState(event)
end sub
sub CheckForeignPlayer()
    PrepareVodFailure()
    event = {GetRoSGNode:ReadPlayerSender, sender:{probeIdentity:"foreign",IsSameNode:SamePlayer}, GetData:ReadState, data:"error"}
    OnPlayerState(event)
    check_value("Foreign player error cannot close or steal the current detail", true, m.player.visible and not m.vodErrorActive and m.playerCloses = 0 and not m.top.focused)
end sub

function ReadState() as String
    return m.data
end function

sub CaptureFocus(value as Boolean)
    m.focused = value
end sub

sub ClosePlayer()
    m.player.visible = false
    m.vodPlaybackScope = invalid
    m.playerCloses = m.playerCloses + 1
end sub

sub RenderVodDetail()
    m.detailRenders = m.detailRenders + 1
end sub

function ReadEmptyVodRetrySnapshot(name as String) as Dynamic
    return invalid
end function

sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.starts.Push({ title: item.contentId, seriesMode: seriesMode, seriesId: seriesId })
end sub

sub PrepareVodFailure()
    m.NAV = [{ id: "vod" }]
    m.navIdx = 0
    m.liveFullscreen = false
    m.player = { probeIdentity: "current", IsSameNode: SamePlayer, CallFunc: ReadEmptyVodRetrySnapshot, visible: true, state: "error" }
    m.top = { SetFocus: CaptureFocus, focused: false }
    m.startupPlayback = false
    m.switchingLive = false
    m.vodErrorActive = false
    m.vodDetailMode = "episode"
    m.scope = invalid
    m.fixtureProvider = "fixture-provider"
    m.vodDetailContextRetired = false
    m.vodDetailViewContext = {scope:m.scope,catalogContext:m.fixtureProvider}
    m.vodDetailOverlay = { visible: false }
    m.content = { visible: false }
    m.rail = { visible: false }
    m.detailRenders = 0
    m.playerCloses = 0
    m.starts = []
    m.lastVodPlaybackItem = { contentId: "same-title" }
    m.lastVodPlaybackSeriesMode = true
    m.lastVodPlaybackSeriesId = "same-series"
end sub

sub Main()
    m.failures = 0
    terminal = { GetData: ReadState, data: "error" }
    PrepareVodFailure()
    NotifyOwnedPlayer(terminal)
    check_value("Terminal error surfaces current detail", true, m.vodErrorActive and m.vodDetailOverlay.visible)
    check_value("Terminal error is playback failure", "VOD-002", m.vodErrorCode)
    check_value("Terminal error closes player once", 1, m.playerCloses)
    check_value("Terminal error does not reload", 0, m.starts.Count())
    NotifyOwnedPlayer(terminal)
    check_value("Duplicate terminal error while modal open does not reload or close", true, m.starts.Count() = 0 and m.playerCloses = 1)
    m.top.focused = false
    HandleVodErrorKey("back")
    check_value("Back restores detail and focus without reload", true, not m.vodErrorActive and m.vodDetailOverlay.visible and m.top.focused and m.detailRenders = 2 and m.starts.Count() = 0)
    PrepareVodFailure()
    NotifyOwnedPlayer(terminal)
    HandleVodErrorKey("OK")
    check_value("Explicit retry starts once", true, not m.vodErrorActive and m.starts.Count() = 1)
    if m.starts.Count() = 1
        retry = m.starts[0]
        check_value("Retry preserves title and series context", true, retry.title = "same-title" and retry.seriesMode and retry.seriesId = "same-series")
    else
        check_value("Retry preserves title and series context", true, false)
    end if
    PrepareVodFailure()
    m.player.state = "playing"
    NotifyOwnedPlayer(terminal)
    check_value("Retired error cannot close a currently playing title", true, m.player.visible and not m.vodErrorActive and m.playerCloses = 0)
    PrepareVodFailure()
    m.player.state = "buffering"
    NotifyOwnedPlayer({ GetData: ReadState, data: "nocodec" })
    check_value("Retired format notice cannot close the new buffering title", true, m.player.visible and not m.vodErrorActive and m.playerCloses = 0)
    PrepareVodFailure()
    m.player.visible = false
    NotifyOwnedPlayer(terminal)
    check_value("A queued error cannot reopen a dismissed title", true, not m.vodErrorActive and m.detailRenders = 0 and m.playerCloses = 0)
    for each terminalState in ["stopped", "closed", "finished"]
        PrepareVodFailure()
        m.player.state = terminalState
        NotifyOwnedPlayer({ GetData: ReadState, data: terminalState })
        check_value("Current " + terminalState + " closes VOD without error", true, m.playerCloses = 1 and not m.vodErrorActive)
    end for
    activeStates = ["buffering", "playing", "paused"]
    terminalStates = ["stopped", "closed", "finished"]
    for i = 0 to terminalStates.Count() - 1
        PrepareVodFailure()
        m.player.state = activeStates[i]
        NotifyOwnedPlayer({ GetData: ReadState, data: terminalStates[i] })
        check_value("Retired " + terminalStates[i] + " preserves current " + activeStates[i], true, m.player.visible and m.playerCloses = 0 and not m.vodErrorActive)
    end for
    CheckPlayingOwnership()
    CheckForeignPlayer()
    if IncludeFourKTerminal() then CheckFourKTerminalDetail()
    print "FAILURES="; m.failures.ToStr()
end sub

sub SavePendingLive()
    m.saveCalls += 1
    m.pendingLiveSave = invalid
end sub

sub PrepareLoadingLivePlayer()
    PrepareVodFailure()
    m.NAV = [{id:"vivo"}]
    m.recoveryState = "LOADING"
    m.recoveryWasPlaying = false
    m.switchingLive = true
    m.watchTimer = {control:"start"}
    m.pendingLiveSave = {channelId:"current"}
    m.player.statusMessage = "Cargando"
    m.saveCalls = 0
end sub

sub CheckPlayingOwnership()
    notification = {GetData:ReadState, data:"playing"}
    PrepareLoadingLivePlayer()
    m.player.visible = false
    m.player.state = "playing"
    m.recoveryState = "IDLE"
    NotifyOwnedPlayer(notification)
    check_value("A hidden player cannot commit a queued playing event", true, m.recoveryState = "IDLE" and m.saveCalls = 0)

    PrepareLoadingLivePlayer()
    m.player.state = "buffering"
    NotifyOwnedPlayer(notification)
    check_value("Retired playing preserves current loading, timer and pending save", true, m.recoveryState = "LOADING" and not m.recoveryWasPlaying and m.switchingLive and m.watchTimer <> invalid and m.saveCalls = 0 and m.player.statusMessage = "Cargando")

    PrepareLoadingLivePlayer()
    m.player.state = "playing"
    timer = m.watchTimer
    NotifyOwnedPlayer(notification)
    check_value("Current playing stops the startup timer and commits the channel", true, m.recoveryState = "PLAYING" and m.recoveryWasPlaying and not m.switchingLive and m.watchTimer = invalid and timer.control = "stop" and m.saveCalls = 1)
end sub

sub CheckFourKTerminalDetail()
    PrepareVodFailure()
    m.player.state = "nocodec"
    m.player.lastErrorDetail = "vod_4k_not_supported"
    NotifyOwnedPlayer({GetData:ReadState, data:"nocodec"})
    check_value("The owned format failure carries its measured 4K detail into the catalog", true, m.vodErrorActive and m.vodErrorCode = "VOD-005" and m.vodErrorDetail = "vod_4k_not_supported" and m.playerCloses = 1)
    check_value("The 4K notice initially focuses the catalog action", 1, m.vodErrorChoice)
    PrepareVodFailure()
    m.player.state = "nocodec"
    NotifyOwnedPlayer({GetData:ReadState, data:"nocodec"})
    check_value("A generic format failure keeps retry initially selected", true, m.vodErrorCode = "VOD-005" and m.vodErrorChoice = 0)
end sub

function CurrentPortalCatalogContext() as Dynamic
    return m.fixtureProvider
end function
