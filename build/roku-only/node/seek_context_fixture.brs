function CommandOf() as String
    return m.command
end function
function SeekEvent(command as String) as Object
    return {GetData:CommandOf,command:command}
end function
sub CycleSub()
end sub
sub SeekBy(seconds as Integer)
    m.requests.Push(seconds)
end sub
sub NudgeSub(delta as Float)
end sub
sub ShowOSD()
end sub
sub FlashAV(message as String)
end sub
sub Main()
    m.failures = 0
    m.menuOpen = false
    m.requests = []
    m.osdMode = "live"
    m.video = {state:"playing",content:{}}
    OnTransport(SeekEvent("seekfwd"))
    check_value("Delayed VOD seek does not reach a Live source", 0, m.requests.Count())
    m.requests = []
    m.osdMode = "vod"
    m.video = {state:"stopped",content:invalid}
    OnTransport(SeekEvent("seekback"))
    check_value("Withdrawn content ignores queued VOD seeks", 0, m.requests.Count())
    m.requests = []
    m.video = {state:"paused",content:{}}
    OnTransport(SeekEvent("seekfwd"))
    check_value("Current paused VOD receives seek forward", 15, m.requests[0])
    m.video.state = "playing"
    OnTransport(SeekEvent("seekback"))
    check_value("Current playing VOD receives seek backward", -15, m.requests[1])
    print "FAILURES="; m.failures.ToStr()
end sub
