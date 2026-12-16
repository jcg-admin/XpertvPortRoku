' Ambas solicitudes tienen la misma generación y el mismo servidor.
' La identidad de los nodos permite distinguir las respuestas.
function session_host() as String
    return "service.invalid"
end function

function replace_pending_owner() as Object
    prepare_player("vod")
    m.vodGen = 17
    TryStartVodViaBridge({urls: ["http://media.invalid/previous.ts"]})
    previous = m.bridgeTask
    TryStartVodViaBridge({urls: ["http://media.invalid/current.ts"]})
    return {previous: previous, current: m.bridgeTask}
end function

sub check_waiting_owner(replies as Object)
    owners = replace_pending_owner()
    owners.previous.result = replies[1]
    check_value("Previous SID ignored while waiting", "", m.bridgeSid)
    retained = owners.current.IsSameNode(m.bridgeTask)
    check_value("Successor retains ownership", true, retained)
    check_value("Loading remains visible", true, m.spinner.visible)
    check_value("No play while waiting", 0, m.audioMenuPlaybackSerial)
    owners.current.result = replies[0]
    check_value("Waiting successor accepted", "current", m.bridgeSid)
    OnControlChanged(field_event(invalid, "stop"))
end sub

sub check_late_success(replies as Object)
    owners = replace_pending_owner()
    previous = owners.previous
    current = owners.current
    check_value("Replaced task stopped", "STOP", previous.control)
    check_value("Same generation", previous.generation, current.generation)
    check_value("Same server", previous.bridgeHost, current.bridgeHost)
    check_value("Independent owners", false, previous.IsSameNode(current))
    check_value("Early success SID", "current", replies[0].sid)
    check_value("Late success SID", "previous", replies[1].sid)
    check_value("Current epoch", current.generation, replies[0].generation)
    check_value("Prior epoch", previous.generation, replies[1].generation)
    current.result = replies[0]
    check_value("Successor adopted", "current", m.bridgeSid)
    check_value("First play issued", 1, m.audioMenuPlaybackSerial)
    previous.result = replies[1]
    url = "http://service.invalid/current/index.m3u8"
    check_value("Late result leaves SID", "current", m.bridgeSid)
    check_value("Late result leaves URL", url, m.video.content.url)
    check_value("Late result cannot replay", 1, m.audioMenuPlaybackSerial)
    check_value("No premature stop", true, m.bridgeStopTask = invalid)
    ' Simula una notificación del propietario actual ya formada en la cola.
    OnBridgeSessionResult(field_event(current, replies[0]))
    check_value("Queued reply plays once", 1, m.audioMenuPlaybackSerial)
    check_value("Terminal owner released", true, m.bridgeTask = invalid)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("Stop stays targeted", "current", m.bridgeStopTask.payload.sid)
    previous.result = replies[1]
    check_value("Late result cannot revive SID", "", m.bridgeSid)
    check_value("Late result cannot resume", "stop", m.video.control)
end sub

sub Main()
    m.failures = 0
    raw = ReadAsciiFile("pkg:/session_results.json")
    replies = ParseJson(raw)
    if type(replies) <> "roArray"
        print "NOT_RUN Missing session results"
        return
    end if
    if replies.Count() <> 2
        print "NOT_RUN Invalid session result count"
        return
    end if
    _brs_.mockFunction("PcBridge_LoadHost", session_host)
    check_waiting_owner(replies)
    check_late_success(replies)
    print "FAILURES="; m.failures.ToStr()
end sub
