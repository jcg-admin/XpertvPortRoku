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
    ' Reproduce un aviso del propietario actual que ya estaba en cola.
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
    if replies.Count() <> 3
        print "NOT_RUN Invalid session result count"
        return
    end if
    _brs_.mockFunction("PcBridge_LoadHost", session_host)
    check_waiting_owner(replies)
    check_late_success(replies)
    check_video_during_replacement(replies)
    check_video_after_rejection(replies)
    check_stopped_failure(replies)
    check_epoch_after_pending_stop(replies)
    print "FAILURES="; m.failures.ToStr()
end sub

' A ya reprodujo video. B espera respuesta en la misma generación.
' El aviso playing en esa ventana sólo puede corresponder a A.
function replace_playing_session(replies as Object) as Object
    prepare_player("vod")
    m.vodGen = 17
    TryStartVodViaBridge({urls: ["http://media.invalid/previous.ts"]})
    first = m.bridgeTask
    first.result = replies[1]
    m.video.state = "playing"
    OnVideoState(field_event(m.video, "playing"))
    TryStartVodViaBridge({urls: ["http://media.invalid/current.ts"]})
    return {first: first, pending: m.bridgeTask}
end function

sub check_video_during_replacement(replies as Object)
    owners = replace_playing_session(replies)
    stop_task = m.bridgeStopTask
    check_value("Retired session targeted", "previous", stop_task.payload.sid)
    check_value("Prior session played", 1, m.audioMenuPlaybackSerial)
    check_value("New SID pending", "", m.bridgeSid)
    OnBridgeSessionResult(field_event(owners.first, replies[1]))
    OnVideoState(field_event(m.video, "playing"))
    state = m.vodPlaybackState
    check_value("Pending session stays loading", "PLAYBACK_LOADING", state)
    check_value("Pending spinner retained", true, m.spinner.visible)
    check_value("Pending SID still absent", "", m.bridgeSid)
    OnVideoState(field_event(m.video, "finished"))
    state = m.top.vodPlaybackState
    check_value("Old finish cannot end wait", "PLAYBACK_LOADING", state)
    check_value("Pending owner retained", true, m.bridgeTask <> invalid)
    owners.pending.result = replies[0]
    check_value("Successor SID after wait", "current", m.bridgeSid)
    check_value("Current session played once", 2, m.audioMenuPlaybackSerial)
    m.video.state = "playing"
    OnVideoState(field_event(m.video, "playing"))
    state = m.top.vodPlaybackState
    check_value("Playing admitted after success", "PLAYBACK_PLAYING", state)
    OnControlChanged(field_event(invalid, "stop"))
    sid = m.bridgeStopTask.payload.sid
    check_value("New session stopped by SID", "current", sid)
end sub

sub check_video_after_rejection(replies as Object)
    owners = replace_playing_session(replies)
    stop_task = m.bridgeStopTask
    owners.pending.result = replies[2]
    state = m.vodPlaybackState
    check_value("Session rejection terminal", "PLAYBACK_FAILED", state)
    check_value("Failure classified", -1005, m.top.lastErrorCode)
    OnBridgeSessionResult(field_event(owners.first, replies[1]))
    OnBridgeSessionResult(field_event(owners.pending, replies[0]))
    check_value("No SID after queued success", "", m.bridgeSid)
    OnVideoState(field_event(m.video, "buffering"))
    check_value("Failed status remains public", "nocodec", m.top.state)
    check_value("Failure keeps spinner off", false, m.spinner.visible)
    OnVideoState(field_event(m.video, "playing"))
    state = m.top.vodPlaybackState
    check_value("Failed session stays failed", "PLAYBACK_FAILED", state)
    check_value("Failure status retained", "nocodec", m.top.state)
    check_value("No additional play", 1, m.audioMenuPlaybackSerial)
    OnControlChanged(field_event(invalid, "stop"))
    retained = stop_task.IsSameNode(m.bridgeStopTask)
    check_value("No global stop after failure", true, retained)
    OnVideoState(field_event(m.video, "playing"))
    state = m.top.vodPlaybackState
    check_value("Failure survives stop", "PLAYBACK_FAILED", state)
    check_value("Stopped content absent", true, m.video.content = invalid)
    check_value("No restart after failed stop", "stop", m.video.control)
    ' Una nueva solicitud puede avanzar incluso tras el fallo anterior.
    TryStartVodViaBridge({urls: ["http://media.invalid/retry.ts"]})
    retry = m.bridgeTask
    ' El nuevo intento usa la generación posterior a STOP.
    reply = ParseJson(FormatJson(replies[0]))
    reply.generation = retry.generation
    retry.result = reply
    m.video.state = "playing"
    OnVideoState(field_event(m.video, "playing"))
    state = m.vodPlaybackState
    check_value("Retry starts fresh playback", "PLAYBACK_PLAYING", state)
    check_value("Retry adopts SID", "current", m.bridgeSid)
    OnControlChanged(field_event(invalid, "stop"))
end sub

' Aísla STOP sin intercalar avisos de video antes de la cancelación.
sub check_stopped_failure(replies as Object)
    owners = replace_playing_session(replies)
    owners.pending.result = replies[2]
    OnControlChanged(field_event(invalid, "stop"))
    state = m.top.vodPlaybackState
    check_value("Stop retains original failure", "PLAYBACK_FAILED", state)
    OnVideoState(field_event(m.video, "playing"))
    state = m.top.vodPlaybackState
    check_value("Stopped failure rejects play", "PLAYBACK_FAILED", state)
    check_value("Stopped failure keeps status", "nocodec", m.top.state)
    check_value("No play after failed stop", 1, m.audioMenuPlaybackSerial)
end sub

' STOP invalida el intento antes de que exista un SID; después se exige
' tanto el nuevo propietario como la nueva época de una respuesta.
sub check_epoch_after_pending_stop(replies as Object)
    owners = replace_pending_owner()
    canceled = owners.current
    OnControlChanged(field_event(invalid, "stop"))
    check_value("Pending task canceled by stop", "STOP", canceled.control)
    check_value("Pending stop has no unscoped remote stop", true, m.bridgeStopTask = invalid)
    OnBridgeSessionResult(field_event(canceled, replies[0]))
    check_value("Canceled result cannot play", 0, m.audioMenuPlaybackSerial)
    TryStartVodViaBridge({urls: ["http://media.invalid/retry.ts"]})
    retry = m.bridgeTask
    check_value("Retry advances epoch", true, retry.generation <> replies[0].generation)
    OnBridgeSessionResult(field_event(retry, replies[0]))
    check_value("Current node cannot admit stale epoch", "", m.bridgeSid)
    check_value("Stale epoch leaves retry subscribed", true, retry.IsSameNode(m.bridgeTask))
    check_value("Stale epoch keeps spinner visible", true, m.spinner.visible)
    valid_reply = ParseJson(FormatJson(replies[0]))
    valid_reply.generation = retry.generation
    OnBridgeSessionResult(field_event(canceled, valid_reply))
    check_value("Fresh epoch cannot admit canceled node", "", m.bridgeSid)
    retry.result = valid_reply
    check_value("Retry accepts its own epoch and SID", "current", m.bridgeSid)
    check_value("Retry issues exactly one play", 1, m.audioMenuPlaybackSerial)
    OnControlChanged(field_event(invalid, "stop"))
end sub
