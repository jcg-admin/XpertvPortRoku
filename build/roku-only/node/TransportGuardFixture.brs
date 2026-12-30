function CommandOf() as String
    return m.command
end function
sub CycleSub()
end sub
sub SeekBy(seconds as Integer)
    m.lastSeek = seconds
end sub
sub NudgeSub(delta as Float)
    m.lastNudge = delta
end sub
sub ShowOSD()
end sub
sub FlashAV(message as String)
    m.notice = message
end sub
sub Main()
    m.failures = 0
    m.menuOpen = false
    evt = {GetData:CommandOf, command:"playpause"}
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
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.video = {state:"playing",control:"stop",content:{kind:"previous"}}
    m.notice = ""
    OnTransport(evt)
    check_value("Pause cannot control previous content during replacement", true, m.video.control = "stop" and m.notice = "")
    OnTransport({GetData:CommandOf,command:"seekfwd"})
    check_value("Seek cannot dispatch against previous content during replacement", invalid, m.lastSeek)
    OnTransport({GetData:CommandOf,command:"sublater"})
    check_value("Title subtitle synchronization remains adjustable", 0.5, m.lastNudge)
    m.vodSourceInstalled = true
    m.video.control = "play"
    OnTransport(evt)
    check_value("Installed replacement can pause normally", "pause", m.video.control)
    OnTransport({GetData:CommandOf,command:"seekback"})
    check_value("Installed replacement still dispatches backward seek", -15, m.lastSeek)
    if CheckTerminalSeek()
        for each terminal in ["error", "stopping", "finished"]
            m.video.state = terminal
            m.lastSeek = invalid
            OnTransport({GetData:CommandOf,command:"seekfwd"})
            check_value("Terminal renderer rejects seek despite retained content: " + terminal, invalid, m.lastSeek)
        end for
        m.video.state = "paused"
        OnTransport({GetData:CommandOf,command:"seekfwd"})
        check_value("Paused owned renderer still permits seek", 15, m.lastSeek)
    end if
    if CheckRendererState()
        ' Una muestra no reconocida no debe sustituir un destino de recuperación.
        for each unknownState in [invalid, "", "none", "connecting"]
            m.video.state = unknownState
            m.lastSeek = invalid
            OnTransport({GetData:CommandOf,command:"seekfwd"})
            check_value("Unestablished renderer blocks forward seek", invalid, m.lastSeek)
            OnTransport({GetData:CommandOf,command:"seekback"})
            check_value("Unestablished renderer blocks backward seek", invalid, m.lastSeek)
        end for
        for each admittedState in ["playing", "paused", "buffering"]
            m.video.state = admittedState
            m.lastSeek = invalid
            OnTransport({GetData:CommandOf,command:"seekfwd"})
            check_value("Established renderer permits forward seek: " + admittedState, 15, m.lastSeek)
            OnTransport({GetData:CommandOf,command:"seekback"})
            check_value("Established renderer permits backward seek: " + admittedState, -15, m.lastSeek)
        end for
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
