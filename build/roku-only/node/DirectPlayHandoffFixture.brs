sub Main()
    m.failures = 0
    m.createdAgents = 0
    m.video = { state: "stopped", SetHttpAgent: CaptureAgent }
    m.top = { displayMode: "preview", detectedVideoCodec: "H.264/AVC" }
    m.progressFill = {}
    m.menuOpen = true
    m.vodDuration = 80
    m.audioMenuPlaybackSerial = 0
    m.preserveSubsOnPlay = true

    PlayUrl("https://first.invalid/live.m3u8", { "X-Fixture-Source": "one" }, true, "hls")
    check_value("hls goes to Video", "hls", m.video.content.streamformat)
    check_value("live flag", true, m.video.content.live)
    check_value("hls receives its headers", "one", m.video.agent.headers["X-Fixture-Source"])
    check_value("starts native playback", "play", m.video.control)
    previousAgent = m.video.agent.serial

    if CheckHandoffTrace()
        m.osdMode = "vod"
        m.vodVariants = [{codec:"H.264/AVC",mediaCode:"TRACE_PRIVATE_MEDIA"}]
        m.vodVariantIdx = 0
    end if
    PlayUrl("https://second.invalid/movie.mp4", invalid, false, "mp4")
    check_value("mp4 goes to Video", "mp4", m.video.content.streamformat)
    check_value("mp4 keeps vod duration", 80, m.video.content.length)
    check_value("mp4 does not inherit source headers", 0, m.video.agent.headers.Count())
    check_value("mp4 uses a new agent", true, m.video.agent.serial <> previousAgent)
    if CheckHandoffTrace()
        m.vodVariants[0].codec = "TRACE_PRIVATE_DECLARED"
        m.top.detectedVideoCodec = "TRACE_PRIVATE_DECLARED"
        PlayUrl("https://synthetic.invalid/watch", {X:"TRACE_PRIVATE_HEADERS"}, false, "TRACE_PRIVATE_FORMAT")
    end if
    print "FAILURES="; m.failures
end sub

function CreateFixtureObject(name as String, nodeType = "" as String) as Object
    if name = "roSGNode" and nodeType = "ContentNode" then return {}
    if name <> "roHttpAgent" then stop
    GetGlobalAA().createdAgents = GetGlobalAA().createdAgents + 1
    return { serial: GetGlobalAA().createdAgents, headers: {}, SetCertificatesFile: IgnoreCertificate, InitClientCertificates: IgnoreClientCertificate, SetHeaders: CaptureHeaders }
end function

sub CaptureAgent(agent as Object)
    m.agent = agent
end sub

sub CaptureHeaders(headers as Object)
    m.headers = headers
end sub

sub IgnoreCertificate(path as String)
end sub

sub IgnoreClientCertificate()
end sub

sub SetPlaybackUiState(state as String)
end sub

sub UpdateVodProgress(position as Integer)
end sub

sub ApplyScreenFormat()
end sub

sub ShowOSD()
end sub

sub SubOff()
end sub

' El temporizador se prueba por separado; aquí se caracteriza el handoff nativo.
sub RetireVodWatchdog()
end sub

sub ArmVodWatchdog(phase as String)
end sub
