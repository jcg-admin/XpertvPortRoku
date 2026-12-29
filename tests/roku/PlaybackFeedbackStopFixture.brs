sub RetireVodWatchdog()
    m.routeEvidenceWhenRetiring = m.vodObservedRouteFormat
end sub
sub SetPlaybackUiState(value as String)
    m.panelState = value
end sub
sub ClosePlayerMenu()
end sub
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
end sub
sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub ResetSubContent()
end sub
sub StopPcBridge()
end sub
function ReadControl() as String
    return m.command
end function
sub UnobserveTimer(field as String)
    m.observed = false
end sub
function TimerNode() as Object
    return m.node
end function
function SameTimer(other as Object) as Boolean
    return m.id = other.id
end function
sub UnobserveStopProxy(field as String)
    m.detached.Push(field)
    if m.scene.proxyTask = invalid then m.ownerCleared += 1
end sub
sub PlayVodUrl()
    m.fallbackStarts += 1
end sub
sub DetachCancelledFallback(field as String)
    m.detachCount += 1
    m.revokedBeforeDetach = m.scene.vodFallbackTimer = invalid
    m.scene.fireFallback({node:m, GetRoSGNode:TimerNode})
end sub
function CreateObservedFallback(key as String) as Object
    return {id:key, control:"start", UnobserveField:DetachCancelledFallback,
        detachCount:0, revokedBeforeDetach:false, scene:m, IsSameNode:SameTimer}
end function
sub Main()
    m.failures = 0
    m.avInfo = {text:"Audio", visible:true}
    m.avTimer = {control:"start", observed:true, UnobserveField:UnobserveTimer}
    timer = m.avTimer
    m.osd = {visible:true}
    m.liveOsd = {visible:true}
    oldOsd = {id:"previous", control:"start", observed:true, UnobserveField:UnobserveTimer, IsSameNode:SameTimer}
    m.osdTimer = oldOsd
    m.video = {control:"play", content:{id:"synthetic"}}
    m.vodGen = 2
    m.liveGen = 3
    m.bridgeUsed = false
    OnControlChanged({GetData:ReadControl, command:"play"})
    check_value("Non-stop command preserves current feedback", true, m.avInfo.visible and timer.control = "start")
    if CheckProxyStop()
        oldProxy = {control:"RUN", UnobserveField:UnobserveStopProxy, detached:[], scene:m, ownerCleared:0}
        m.proxyTask = oldProxy
    end if
    if CheckFallbackStop()
        m.fallbackStarts = 0
        m.fireFallback = OnVodFallbackTimer
        stoppedFallback = CreateObservedFallback("stop")
        m.vodFallbackTimer = stoppedFallback
    end if
    if CheckDataStop()
        m.osdMode = "vod"
        m.vodVariants = [{codec:"fixture-a"}, {codec:"fixture-b"}]
        m.vodVariantIdx = 0
        m.subLangIdx = -1
        m.tsSelectable = true
        m.tsAudioTracks = [{idx:0}]
        m.fallbackStarts = 0
        m.top = {}
    end if
    if CheckEvidenceStop() then m.vodObservedRouteFormat = {format:"hls"}
    OnControlChanged({GetData:ReadControl, command:"stop"})
    check_value("Stop still clears video and advances both generations", true, m.video.content = invalid and m.video.control = "stop" and m.liveGen = 4 and m.vodGen = 3 and m.panelState = "none")
    check_value("Stop clears on-screen feedback", false, m.avInfo.visible)
    check_value("Stop detaches and retires the feedback timer", true, m.avTimer = invalid and timer.control = "stop" and not timer.observed)
    check_value("Stop hides both playback OSDs immediately", true, not m.osd.visible and not m.liveOsd.visible)
    check_value("Stop detaches the OSD timer observer", true, m.osdTimer = invalid and oldOsd.control = "stop" and not oldOsd.observed)
    m.osd.visible = true
    m.liveOsd.visible = true
    HideOSD({GetRoSGNode:TimerNode,node:oldOsd})
    check_value("Queued old OSD fire cannot hide a newly shown overlay", true, m.osd.visible and m.liveOsd.visible)
    if CheckProxyStop()
        check_value("Stop removes both Live proxy observers", "ready,error", oldProxy.detached.Join(","))
        check_value("Stop revokes the Live proxy before detaching its observers", true, m.proxyTask = invalid and oldProxy.ownerCleared = 2 and oldProxy.control = "STOP")
    end if
    if CheckFallbackStop()
        check_value("Stop revokes and detaches the pending VOD fallback", true, m.vodFallbackTimer = invalid and stoppedFallback.control = "stop" and stoppedFallback.detachCount = 1 and stoppedFallback.revokedBeforeDetach)
        replacedFallback = CreateObservedFallback("replaced")
        m.vodFallbackTimer = replacedFallback
        RetireVodSelection()
        check_value("Selection change revokes and detaches the pending VOD fallback", true, m.vodFallbackTimer = invalid and replacedFallback.control = "stop" and replacedFallback.detachCount = 1 and replacedFallback.revokedBeforeDetach)
        stopNotice = {node:stoppedFallback, GetRoSGNode:TimerNode}
        oldNotice = {node:replacedFallback, GetRoSGNode:TimerNode}
        m.vodFallbackTimer = CreateObservedFallback("current")
        OnVodFallbackTimer(stopNotice)
        OnVodFallbackTimer(oldNotice)
        check_value("Reentrant and queued cancelled notices do not launch or consume the successor", true, m.fallbackStarts = 0 and m.vodFallbackTimer.id = "current")
    end if
    if CheckDataStop()
        check_value("Stop retires the prior title's offered variants and TS tracks", true, m.vodVariants.Count() = 0 and not m.tsSelectable and m.tsAudioTracks = invalid)
        SwitchVodVariantByIndex(1)
        check_value("A retired quality choice cannot reopen a stopped title", 0, m.fallbackStarts)
    end if
    if CheckEvidenceStop()
        check_value("Explicit stop clears route evidence before watchdog retirement", true, m.routeEvidenceWhenRetiring = invalid and m.vodObservedRouteFormat = invalid)
        m.vodObservedRouteFormat = {format:"mp4"}
        RetireVodSelection()
        check_value("Selection retirement clears route evidence before watchdog retirement", true, m.routeEvidenceWhenRetiring = invalid and m.vodObservedRouteFormat = invalid)
    end if
    print "FAILURES="; m.failures.ToStr()
end sub

function Hardware_CodecSupported(info as Dynamic, codec as String) as Boolean
    return true
end function
function ReadVideoBridgeHost() as String
    return ""
end function
function CurPos() as Integer
    return 0
end function
sub FlashAV(message as String)
end sub
sub UpdateVodOsdMeta()
end sub
