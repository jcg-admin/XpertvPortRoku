function CommandOf() as String
    return "playpause"
end function
sub CycleSub()
end sub
sub SeekBy(seconds as Integer)
end sub
sub NudgeSub(delta as Float)
end sub
sub ShowOSD()
end sub
sub FlashAV(message as String)
    m.notice = message
end sub
sub Main()
    m.failures = 0
    m.menuOpen = false
    evt = {GetData:CommandOf}
    m.video = {state:"stopped",control:"stop",content:invalid}
    OnTransport(evt)
    check_value("Cancelled content does not accept pause", "stop", m.video.control)
    m.video = {state:"error",control:"stop",content:{}}
    OnTransport(evt)
    check_value("Terminal Video does not report a pause", "stop", m.video.control)
    m.video = {state:"playing",control:"play",content:{}}
    OnTransport(evt)
    check_value("Active playback can still pause", "pause", m.video.control)
    m.video.state = "paused"
    OnTransport(evt)
    check_value("Paused active playback can still resume", "resume", m.video.control)
    print "FAILURES="; m.failures.ToStr()
end sub
