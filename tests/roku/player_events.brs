' Un evento entrega los dos campos consultados por el reproductor.
function event_source() as Dynamic
    return m.source
end function

function event_payload() as Dynamic
    return m.payload
end function

function field_event(source as Dynamic, payload as Dynamic) as Object
    return {
        source: source
        payload: payload
        GetRoSGNode: event_source
        GetData: event_payload
    }
end function

function video_has_field(field as String) as Boolean
    return m.DoesExist(field)
end function

' El video y la vista sólo reciben escrituras. No se llama a init ni a red.
sub prepare_player(mode as String)
    m.top.displayMode = "embedded"
    m.top.state = "initial"
    m.top.detectedVideoCodec = ""
    m.video = {control: "stop", state: "none", HasField: video_has_field}
    m.video.availableAudioTracks = []
    m.video.audioTrack = ""
    m.video.seek = -1
    m.spinner = {visible: false}
    m.osd = {visible: false}
    m.liveOsd = {visible: false}
    m.avInfo = {}
    m.progressFill = {}
    m.subLabel = {}
    m.subShadow = {}
    m.subGroup = {}
    m.menuOpen = false
    m.osdMode = mode
    m.acceptLiveVideoEvents = false
    m.vodIgnoreTerminal = true
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.playingVod = false
    m.playStartedAt = 0
    m.pendingVodSeek = 0
    m.vodDuration = 0
    m.vodGen = 8
    m.liveGen = 13
    m.audioMenuPlaybackSerial = 0
    m.manualAudioSet = false
    m.autoAudioPicked = false
    m.preserveSubsOnPlay = false
    m.bridgeTask = invalid
    m.bridgeStopTask = invalid
    m.bridgeSid = ""
    m.bridgeSessionHost = ""
    m.bridgeUsed = false
    m.playingBridge = false
    m.proxyTask = invalid
    m.tsProxyTask = invalid
    m.tsAudioTracks = invalid
end sub
