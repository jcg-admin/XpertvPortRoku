sub check_live_owner()
    prepare_player("live")
    m.video.state = "buffering"
    OnVideoState(field_event(m.video, "buffering"))
    check_value("Unarmed live state ignored", "initial", m.top.state)
    m.proxyTask = CreateObject("roSGNode", "ManifestProxy")
    prior = CreateObject("roSGNode", "ManifestProxy")
    prior.generation = m.liveGen
    m.proxyTask.generation = m.liveGen - 1
    m.lastDirectUrl = "http://direct.invalid/live.m3u8"
    OnProxyReady(field_event(prior, true))
    check_value("Foreign proxy cannot play", 0, m.audioMenuPlaybackSerial)
    OnProxyError(field_event(m.proxyTask, "timeout"))
    check_value("Old epoch cannot fall back", 0, m.audioMenuPlaybackSerial)
    m.proxyTask.generation = m.liveGen
    OnProxyReady(field_event(m.proxyTask, false))
    check_value("False ready cannot play", 0, m.audioMenuPlaybackSerial)
    OnProxyReady(field_event(m.proxyTask, true))
    check_value("Live proxy starts once", 1, m.audioMenuPlaybackSerial)
    expected = "http://127.0.0.1:8888/live.m3u8"
    check_value("Local playlist URL", expected, m.video.content.url)
    check_value("Local playlist format", "hls", m.video.content.streamformat)
    check_value("Live control write", "play", m.video.control)
    m.video.state = "buffering"
    OnVideoState(field_event(m.video, "buffering"))
    check_value("Live buffering after play", true, m.spinner.visible)
    OnProxyError(field_event(m.proxyTask, "timeout"))
    check_value("Direct fallback", m.lastDirectUrl, m.video.content.url)
    check_value("Fallback changes serial", 2, m.audioMenuPlaybackSerial)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("Disarmed on stop", false, m.acceptLiveVideoEvents)
    OnVideoState(field_event(m.video, "playing"))
    check_value("Late live state ignored", "buffering", m.top.state)
end sub

sub check_video_states()
    prepare_player("vod")
    m.pendingVodSeek = 31
    m.video.state = "finished"
    OnVideoState(field_event(m.video, "finished"))
    check_value("Early terminal stays internal", "initial", m.top.state)
    check_value("Early terminal recorded", "finished", m.previousVideoState)
    m.video.state = "buffering"
    OnVideoState(field_event(m.video, "buffering"))
    check_value("Buffering lifts guard", false, m.vodIgnoreTerminal)
    check_value("Buffering preserves seek", 31, m.pendingVodSeek)
    m.video.state = "playing"
    OnVideoState(field_event(m.video, "playing"))
    check_value("Playing state", "PLAYBACK_PLAYING", m.top.vodPlaybackState)
    check_value("Playing ends spinner", false, m.spinner.visible)
    check_value("Applied pending position", 31, m.video.seek)
    check_value("Seek consumed", 0, m.pendingVodSeek)
    m.video.seek = -1
    OnVideoState(field_event(m.video, "playing"))
    check_value("Duplicate playing does not seek again", -1, m.video.seek)
    m.video.state = "paused"
    OnVideoState(field_event(m.video, "paused"))
    check_value("Paused indicator", true, m.uiPaused)
    m.video.state = "finished"
    OnVideoState(field_event(m.video, "finished"))
    check_value("Finished state", "PLAYBACK_FINISHED", m.vodPlaybackState)
end sub

sub check_late_playing()
    prepare_player("vod")
    m.pendingVodSeek = 31
    retired = {state: "playing", fixtureNodeId: m.fixtureVideoSerial - 1,
               IsSameNode: fixture_video_is_same_node}
    ' Dato igual, pero el aviso conserva la identidad del emisor anterior.
    m.video.state = "playing"
    OnVideoState(field_event(retired, "playing"))
    check_value("Foreign playing preserves the pending seek", 31, m.pendingVodSeek)
    check_value("Foreign playing cannot seek the current Video", -1, m.video.seek)
    check_value("Foreign playing cannot publish the current state", "initial", m.top.state)
    OnControlChanged(field_event(invalid, "stop"))
    check_value("VOD cancellation", "PLAYBACK_CANCELLED", m.vodPlaybackState)
    OnVideoState(field_event(retired, "playing"))
    state = m.vodPlaybackState
    check_value("Playing after stop ignored", "PLAYBACK_CANCELLED", state)
    check_value("Player control still stopped", "stop", m.video.control)
    prepare_player("vod")
    OnControlChanged(field_event(invalid, "stop"))
    OnVideoState(field_event(m.video, "playing"))
    state = m.top.vodPlaybackState
    check_value("Same video after stop ignored", "PLAYBACK_CANCELLED", state)
end sub

sub Main()
    m.failures = 0
    check_live_owner()
    check_video_states()
    check_late_playing()
    print "FAILURES="; m.failures.ToStr()
end sub
