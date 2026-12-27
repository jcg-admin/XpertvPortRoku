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
sub Main()
    m.failures = 0
    m.avInfo = {text:"Audio", visible:true}
    m.avTimer = {control:"start", observed:true, UnobserveField:UnobserveTimer}
    timer = m.avTimer
    m.video = {control:"play", content:{id:"synthetic"}}
    m.vodGen = 2
    m.liveGen = 3
    m.bridgeUsed = false
    OnControlChanged({GetData:ReadControl, command:"play"})
    check_value("Non-stop command preserves current feedback", true, m.avInfo.visible and timer.control = "start")
    OnControlChanged({GetData:ReadControl, command:"stop"})
    check_value("Stop still clears video and advances both generations", true, m.video.content = invalid and m.video.control = "stop" and m.liveGen = 4 and m.vodGen = 3 and m.panelState = "none")
    check_value("Stop clears on-screen feedback", false, m.avInfo.visible)
    check_value("Stop detaches and retires the feedback timer", true, m.avTimer = invalid and timer.control = "stop" and not timer.observed)
    print "FAILURES="; m.failures.ToStr()
end sub
