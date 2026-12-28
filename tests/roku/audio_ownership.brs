sub check_video_tracks()
    prepare_player("vod")
    m.video.content = {}
    english = {Track: "original", Language: "eng"}
    spanish = {Track: "spanish", Language: "spa"}
    local = {Track: "local", Language: "es-MX"}
    m.video.audioTrack = "original"
    m.video.availableAudioTracks = [english]
    OnAvailableAudioTracks(field_event(m.video, true))
    check_value("Wait for more tracks", false, m.autoAudioPicked)
    m.video.availableAudioTracks = [english, spanish, local]
    OnAvailableAudioTracks(field_event(m.video, true))
    check_value("Prefer Mexican Spanish", "local", m.video.audioTrack)
    m.video.audioTrack = "original"
    OnAvailableAudioTracks(field_event(m.video, true))
    check_value("Do not auto pick twice", "original", m.video.audioTrack)
    m.autoAudioPicked = false
    m.manualAudioSet = true
    OnAvailableAudioTracks(field_event(m.video, true))
    check_value("Respect manual choice", "original", m.video.audioTrack)
    m.manualAudioSet = false
    m.video.content = invalid
    OnAvailableAudioTracks(field_event(m.video, true))
    check_value("Retired content ignored", false, m.autoAudioPicked)
end sub

sub check_proxy_transfer()
    prepare_player("vod")
    url = "http://media.invalid/first.ts"
    StartTsAudioProxy(url, {}, "spa,spa", 1)
    prior = m.tsProxyTask
    check_value("First proxy requested", "RUN", prior.control)
    first = FormatJson([{pid: 257}, {pid: 263}])
    prior.selectedAudioIdx = 1
    prior.detectedTracksJson = first
    check_value("Initial selection", 1, m.tsActiveAudioIdx)
    check_value("Initial selected PID", 263, m.tsAudioTracks[1].pid)
    StartTsAudioProxy("http://media.invalid/next.ts", {}, "spa", 0)
    owner = m.tsProxyTask
    check_value("Prior stop requested", true, prior.stopReq)
    check_value("Prior control", "STOP", prior.control)
    check_value("Replacement has new identity", false, prior.IsSameNode(owner))
    check_value("Owner keeps generation", 8, owner.generation)
    check_value("Owner target changes", 0, owner.targetAudioIdx)
    check_value("Serial advances on transfer", 2, m.audioMenuPlaybackSerial)
    check_value("Prior inventory still visible", 263, m.tsAudioTracks[1].pid)
    current = FormatJson([{pid: 270}])
    prior.selectedAudioIdx = 0
    prior.detectedTracksJson = current
    OnTsProxyTracks(field_event(prior, current))
    check_value("Old notification rejected", 2, m.tsAudioTracks.Count())
    owner.selectedAudioIdx = 1
    owner.detectedTracksJson = current
    check_value("Invalid index rejected", 2, m.tsAudioTracks.Count())
    owner.selectedAudioIdx = 0
    owner.detectedTracksJson = current
    check_value("Corrected index accepted", 0, m.tsActiveAudioIdx)
    check_value("New inventory admitted", 270, m.tsAudioTracks[0].pid)
    OnTsProxyTracks(field_event(owner, first))
    check_value("Old JSON rejected", 1, m.tsAudioTracks.Count())
    owner.selectedAudioIdx = -1
    owner.detectedTracksJson = current
    check_value("Inventory without selection", -1, m.tsActiveAudioIdx)
    owner.detectedTracksJson = "[]"
    check_value("Empty notification admitted", 0, m.tsAudioTracks.Count())
    owner.generation = m.vodGen - 1
    owner.detectedTracksJson = first
    check_value("Earlier generation ignored", 0, m.tsAudioTracks.Count())
    owner.generation = m.vodGen
    owner.proxyUrl = "http://proxy.invalid/next.ts"
    owner.ready = true
    check_value("Current TS URL", owner.proxyUrl, m.video.content.url)
    check_value("TS content format", "ts", m.video.content.streamformat)
    readySerial = m.audioMenuPlaybackSerial
    owner.ready = true
    check_value("Repeated ready cannot restart the owned attempt", readySerial, m.audioMenuPlaybackSerial)
    m.vodDirectUrl = url
    m.vodDirectHeaders = invalid
    m.vodTargetAudioIdx = 1
    m.manualAudioSet = true
    OnTsProxyError(field_event(prior, "timeout"))
    check_value("Stale error ignored", true, owner.IsSameNode(m.tsProxyTask))
    owner.error = "timeout"
    check_value("Failure requests stop", true, owner.stopReq)
    check_value("Failure detaches owner", true, m.tsProxyTask = invalid)
    check_value("Failure clears tracks", true, m.tsAudioTracks = invalid)
    check_value("Failure clears target", -1, m.vodTargetAudioIdx)
    check_value("Failure clears manual mode", false, m.manualAudioSet)
    check_value("Direct fallback after failure occurs once", true, m.video.content.url = url and m.audioMenuPlaybackSerial = readySerial + 1)
    fallbackSerial = m.audioMenuPlaybackSerial
    OnTsProxyReady(field_event(owner, true))
    check_value("Late ready cannot play", fallbackSerial, m.audioMenuPlaybackSerial)
end sub

sub check_audio_route()
    prepare_player("vod")
    m.vodDuration = 180
    m.vodTargetAudioIdx = -1
    m.vodVariantIdx = 0
    hint = "American English / spa"
    m.vodVariants = [{audioInfo: hint}]
    rank = AudioTokenPenalty("American English")
    check_value("Player classifies English", 800, rank)
    check_value("Player prefers Spanish", 50, VodAudioPenalty(hint))
    LaunchVodStream("http://media.invalid/item.ts", {}, "ts")
    check_value("Selection delegated to proxy", true, m.tsSelectable)
    check_value("Proxy receives original hint", hint, m.tsProxyTask.audioInfo)
    check_value("Proxy gets automatic mode", -1, m.tsProxyTask.targetAudioIdx)
    StopTsProxy()
end sub

sub Main()
    m.failures = 0
    check_video_tracks()
    check_proxy_transfer()
    check_audio_route()
    print "FAILURES="; m.failures.ToStr()
end sub
