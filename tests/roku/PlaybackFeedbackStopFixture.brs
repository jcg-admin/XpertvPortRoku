sub RetireVodWatchdog()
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
    print "FAILURES="; m.failures.ToStr()
end sub
