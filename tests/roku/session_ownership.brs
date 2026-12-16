' El intérprete conserva campos de nodo, pero no ejecuta el Task al dar RUN.
sub start_session()
    prepare_player("vod")
    m.pendingVodSeek = 13
    variant = {urls: ["http://media.invalid/item.ts"], audioInfo: "spa"}
    _brs_.testData.session_host = "first.invalid"
    TryStartVodViaBridge(variant)
end sub

function session_reply(sid as String, generation as Integer) as Object
    return {
        ok: true
        generation: generation
        playUrl: "http://media.invalid/" + sid + ".m3u8"
        sid: sid
        encoder: "AVC"
    }
end function

sub check_pending_stop()
    start_session()
    prior = m.bridgeTask
    check_value("Session request", "session", prior.action)
    check_value("Seek transferred to session", 13, prior.payload.startSec)
    check_value("Session consumes pending seek", 0, m.pendingVodSeek)
    check_value("Session generation", 8, prior.generation)
    check_value("Loading before SID", "PLAYBACK_LOADING", m.vodPlaybackState)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("Pending task stop requested", "STOP", prior.control)
    check_value("Pending owner detached", true, m.bridgeTask = invalid)
    check_value("No global stop issued", true, m.bridgeStopTask = invalid)
    check_value("Pending host cleared", "", m.bridgeSessionHost)
    check_value("Stop advances VOD epoch", 9, m.vodGen)
    prior.result = session_reply("late", 8)
    check_value("Late SID after stop ignored", "", m.bridgeSid)
    check_value("Late success cannot play", 0, m.audioMenuPlaybackSerial)
    check_value("Still cancelled", "PLAYBACK_CANCELLED", m.vodPlaybackState)
end sub

sub check_replacement()
    start_session()
    prior = m.bridgeTask
    RetireVodSelection()
    check_value("Retirement stops first task", "STOP", prior.control)
    check_value("No stop on retirement", true, m.bridgeStopTask = invalid)
    check_value("Retirement keeps generation", 8, m.vodGen)
    _brs_.testData.session_host = "second.invalid"
    TryStartVodViaBridge({urls: ["http://media.invalid/other.ts"]})
    owner = m.bridgeTask
    check_value("Distinct task identity", false, owner.IsSameNode(prior))
    prior.result = session_reply("first", 8)
    OnBridgeSessionResult(field_event(prior, session_reply("queued", 8)))
    check_value("Old owner same generation", "", m.bridgeSid)
    stale = {ok: false, generation: 8, error: "timeout"}
    prior.result = stale
    check_value("Old error keeps successor loading", true, m.spinner.visible)
    owner.result = session_reply("wrong", 7)
    check_value("Current owner old generation", 0, m.audioMenuPlaybackSerial)
    reply = session_reply("current", 8)
    owner.result = reply
    check_value("Current SID stored", "current", m.bridgeSid)
    check_value("Current host stored", "second.invalid", m.bridgeSessionHost)
    check_value("Session starts HLS", "hls", m.video.content.streamformat)
    url = "http://media.invalid/current.m3u8"
    check_value("Session routes current URL", url, m.video.content.url)
    check_value("One accepted result", 1, m.audioMenuPlaybackSerial)
    check_value("Play still loading", "PLAYBACK_LOADING", m.vodPlaybackState)
    owner.result = reply
    check_value("Duplicate success ignored", 1, m.audioMenuPlaybackSerial)
    OnBridgeSessionResult(field_event(owner, session_reply("late", 8)))
    check_value("Queued duplicate keeps SID", "current", m.bridgeSid)
    check_value("Queued duplicate keeps serial", 1, m.audioMenuPlaybackSerial)
    OnControlChanged(field_event(invalid, "stop"))
    stop_task = m.bridgeStopTask
    check_value("Targeted stop action", "stop", stop_task.action)
    check_value("Stop captures host", "second.invalid", stop_task.bridgeHost)
    check_value("Stop captures SID", "current", stop_task.payload.sid)
    check_value("Local SID cleared", "", m.bridgeSid)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("No second stop", true, stop_task.IsSameNode(m.bridgeStopTask))
    owner.result = reply
    check_value("Stopped result cannot replay", 1, m.audioMenuPlaybackSerial)
end sub

sub check_session_failure()
    start_session()
    reply = {generation: 8, ok: false, error: "timeout"}
    failed_owner = m.bridgeTask
    failed_owner.result = reply
    check_value("Timeout state", "PLAYBACK_FAILED", m.vodPlaybackState)
    check_value("Failure published", "nocodec", m.top.state)
    check_value("Bridge error code", -1005, m.top.lastErrorCode)
    check_value("Timeout does not restore seek", 0, m.pendingVodSeek)
    OnBridgeSessionResult(field_event(failed_owner, session_reply("late", 8)))
    state = m.vodPlaybackState
    check_value("Late success keeps failed state", "PLAYBACK_FAILED", state)
    check_value("Late success cannot adopt SID", "", m.bridgeSid)
    serial = m.audioMenuPlaybackSerial
    check_value("Late success cannot start playback", 0, serial)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("Failure preserved", "PLAYBACK_FAILED", m.vodPlaybackState)
end sub

sub check_missing_sid()
    start_session()
    owner = m.bridgeTask
    owner.result = session_reply("", 8)
    check_value("SID absent on success", "", m.bridgeSid)
    check_value("URL accepted without SID", 1, m.audioMenuPlaybackSerial)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("No untargeted stop", true, m.bridgeStopTask = invalid)
end sub

function configured_host() as String
    return _brs_.testData.session_host
end function

sub Main()
    _brs_.mockFunction("PcBridge_LoadHost", configured_host)
    m.failures = 0
    check_pending_stop()
    check_replacement()
    check_session_failure()
    check_missing_sid()
    print "FAILURES="; m.failures.ToStr()
end sub
