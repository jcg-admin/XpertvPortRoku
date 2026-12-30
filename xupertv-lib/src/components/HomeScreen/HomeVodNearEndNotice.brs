function VodNearEndWasCancelled(navigation as Dynamic) as Boolean
    cancelled = m.vodNearEndCancelled
    if Type(cancelled) <> "roAssociativeArray" or Type(navigation) <> "roAssociativeArray" then return false
    if m.player = invalid or m.vodPlaybackScope = invalid then return false
    if cancelled.scope <> m.vodPlaybackScope or cancelled.scope <> CurrentWatchScope() then return false
    if cancelled.epoch <> m.vodEpisodeNavigationEpoch or cancelled.epoch <> navigation.epoch then return false
    return cancelled.contentId = navigation.contentId and cancelled.seriesId = navigation.seriesId and cancelled.contentId = m.player.vodContentId and cancelled.seriesId = m.player.vodSeriesContentId
end function

function SameHomeNearEndOwner(previous as Dynamic, current as Dynamic) as Boolean
    if Type(previous) <> "roAssociativeArray" or Type(current) <> "roAssociativeArray" then return false
    return previous.epoch = current.epoch and previous.contentId = current.contentId and previous.seriesId = current.seriesId and previous.targetId = current.targetId and previous.targetSeriesId = current.targetSeriesId and previous.generation = current.generation and previous.attempt = current.attempt
end function

sub ClearHomeVodNearEndNotice()
    m.vodNearEndOwner = invalid
    m.vodNearEndFocus = -1
    if m.vodNearEndPanel <> invalid then m.vodNearEndPanel.visible = false
end sub

sub RetireHomeVodNearEndNotice()
    ClearHomeVodNearEndNotice()
    scene = m.vodNearEndScene
    m.vodNearEndScene = invalid
    if scene <> invalid then scene.UnobserveField("dialog")
end sub

function ObserveHomeNearEndDialog(scene as Object) as Boolean
    previous = m.vodNearEndScene
    if previous <> invalid
        if previous.IsSameNode(scene) then return true
        previous.UnobserveField("dialog")
        m.vodNearEndScene = invalid
    end if
    if not scene.ObserveField("dialog", "OnHomeNearEndDialogChanged") then return false
    m.vodNearEndScene = scene
    return true
end function

sub OnHomeNearEndDialogChanged(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.vodNearEndScene = invalid then return
    if not sender.IsSameNode(m.vodNearEndScene) then return
    if sender.dialog <> invalid
        ClearHomeVodNearEndNotice()
    else
        RefreshHomeVodNearEndNotice()
    end if
end sub

function CurrentHomeVodNearEndNotice() as Dynamic
    if m.vodNearEndObserver <> true or m.player = invalid or m.top = invalid then return invalid
    if m.top.visible <> true or not m.player.visible or m.player.displayMode <> "fullscreen" or m.player.menuOpen = true then return invalid
    if m.player.state <> "playing" or m.vodPlaybackScope = invalid or m.vodPlaybackScope <> CurrentWatchScope() then return invalid
    if not VodNextEpisodeOfferEnabled() or m.vodDetailWarning <> invalid or m.vodEpisodeSeasonRequest <> invalid then return invalid
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog <> invalid then return invalid
    if not ObserveHomeNearEndDialog(scene) then return invalid
    request = m.player.CallFunc("GetVodNextEpisodeNotice")
    if Type(request) <> "roAssociativeArray" then return invalid
    if request.direction <> "next" or request.pending <> false then return invalid
    if Type(request.remainingSeconds) <> "Integer" and Type(request.remainingSeconds) <> "roInt" then return invalid
    if request.remainingSeconds < 1 or request.remainingSeconds > 10 then return invalid
    if VodNearEndWasCancelled(request) then return invalid
    target = ResolveVodEpisodeNavigationTarget(request,false)
    if target = invalid or target.pending = true then return invalid
    return request
end function

sub RenderHomeVodNearEndNotice(request as Object)
    if m.vodNearEndPanel = invalid then return
    if not SameHomeNearEndOwner(m.vodNearEndOwner,request) then m.vodNearEndFocus = -1
    m.vodNearEndOwner = request
    m.vodNearEndTitle.text = "Siguiente episodio"
    m.vodNearEndCountdown.text = "Quedan " + request.remainingSeconds.ToStr() + " s"
    m.vodNearEndPlay.color = "0xFFFFFFFF"
    m.vodNearEndCancel.color = "0xFFFFFFFF"
    m.vodNearEndHint.text = "↑ Ver opciones"
    if m.vodNearEndFocus = 0
        m.vodNearEndPlay.color = "0x39BBFFFF"
        m.vodNearEndHint.text = "OK: elegir   ↓: volver"
    else if m.vodNearEndFocus = 1
        m.vodNearEndCancel.color = "0x39BBFFFF"
        m.vodNearEndHint.text = "OK: elegir   ↓: volver"
    end if
    m.vodNearEndPanel.visible = true
end sub

sub RefreshHomeVodNearEndNotice()
    request = CurrentHomeVodNearEndNotice()
    if request = invalid
        ClearHomeVodNearEndNotice()
    else
        RenderHomeVodNearEndNotice(request)
    end if
end sub

sub OnVodNearEndNotice(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid or m.player = invalid then return
    if not sender.IsSameNode(m.player) then return
    RefreshHomeVodNearEndNotice()
end sub

function HandleVodNearEndKey(key as String) as Boolean
    if m.vodNearEndPanel = invalid or m.vodNearEndPanel.visible <> true then return false
    focused = m.vodNearEndFocus >= 0
    request = CurrentHomeVodNearEndNotice()
    if request = invalid or not SameHomeNearEndOwner(m.vodNearEndOwner,request)
        ClearHomeVodNearEndNotice()
        return focused and key = "OK"
    end if
    if key = "up"
        m.vodNearEndFocus = 0
        RenderHomeVodNearEndNotice(request)
        return true
    else if key = "down" and focused
        m.vodNearEndFocus = -1
        RenderHomeVodNearEndNotice(request)
        return true
    else if (key = "left" or key = "right") and focused
        if key = "right" then m.vodNearEndFocus = 1 else m.vodNearEndFocus = 0
        RenderHomeVodNearEndNotice(request)
        return true
    else if key = "OK" and focused
        selected = m.vodNearEndFocus
        ClearHomeVodNearEndNotice()
        if selected = 1
            m.vodNearEndCancelled = {scope:m.vodPlaybackScope,epoch:request.epoch,contentId:request.contentId,seriesId:request.seriesId}
        else
            ApplyVodEpisodeNavigation(request,false)
        end if
        return true
    end if
    if key = "left" or key = "right" or key = "fastforward" or key = "rewind" or key = "play" or key = "back" or key = "options" or key = "OK" then ClearHomeVodNearEndNotice()
    return false
end function
