sub Init()
    m.video = m.top.FindNode("video")
    m.menu = m.top.FindNode("menu")
    m.status = m.top.FindNode("status")
    m.caseId = ""
    m.active = false
    m.attempt = 0
    m.cases = [
        { id: "ROKU-LAN-HLS-VIDEO", path: "followup-video/index.m3u8", format: "hls" }
        { id: "ROKU-LAN-HLS-AV", path: "followup-av/index.m3u8", format: "hls" }
        { id: "ROKU-LAN-TS-AV", path: "av.ts", format: "" }
        { id: "ROKU-LAN-SUBRIP", path: "av/index.m3u8", format: "hls" }
    ]
    root = CreateObject("roSGNode", "ContentNode")
    for each row in m.cases
        item = root.CreateChild("ContentNode")
        item.title = row.id
    end for
    m.menu.content = root
    m.menu.ObserveField("itemSelected", "StartCase")
    m.video.ObserveField("state", "ObserveVideo")
    m.video.ObserveField("position", "ObservePosition")
    m.menu.SetFocus(true)
end sub

sub StartCase()
    if m.active or m.video.state = "stopping" then return
    idx = m.menu.itemSelected
    if idx < 0 or idx >= m.cases.Count() then return
    base = FixtureOrigin()
    if base = "" then
        m.status.text = "Falta configurar origen LAN"
        return
    end if
    row = m.cases[idx]
    content = CreateObject("roSGNode", "ContentNode")
    content.url = base + "/media/" + row.path
    if row.format <> "" then content.streamFormat = row.format
    if row.id = "ROKU-LAN-SUBRIP"
        subtitle = base + "/media/diagnostic.srt"
        content.SubtitleTracks = [{ Language: "spa", Description: "XPR diagnostico", TrackName: subtitle }]
    end if
    m.caseId = row.id
    m.active = true
    m.attempt = m.attempt + 1
    m.clock = CreateObject("roTimespan")
    m.firstPlayingLogged = false
    m.firstPositionLogged = false
    m.lastAudioObservation = ""
    m.menu.visible = false
    m.video.visible = true
    m.video.content = content
    m.video.SetFocus(true)
    m.clock.Mark()
    now = CreateObject("roDateTime")
    LogDiagnostic("START", "utc_s=" + now.AsSeconds().ToStr())
    m.video.control = "play"
end sub

sub ObserveVideo()
    if not m.active then return
    state = m.video.state
    LogDiagnostic("STATE", state)
    if state = "playing" and not m.firstPlayingLogged
        m.firstPlayingLogged = true
        LogDiagnostic("FIRST_PLAYING", "")
        ObserveAudioSnapshot()
    end if
    if state = "error"
        LogDiagnostic("ERROR_CODE", m.video.errorCode.ToStr())
        ShowMenu("Error observado")
    else if state = "finished"
        ShowMenu("Finalizado; confirma resultado observado")
    end if
end sub

sub LogDiagnostic(kind as String, details as String)
    print "XPR_DIAGNOSTIC " + kind + " " + m.caseId + " attempt=" + m.attempt.ToStr() + " elapsed_ms=" + m.clock.TotalMilliseconds().ToStr() + " " + details
end sub

sub ObservePosition()
    if not m.active or m.video.state <> "playing" then return
    position = m.video.position
    if position = invalid or position <= 0 then return
    if not m.firstPositionLogged
        m.firstPositionLogged = true
        LogDiagnostic("FIRST_PROGRESS", "position=" + position.ToStr())
    end if
    ObserveAudioSnapshot()
end sub

sub ObserveAudioSnapshot()
    trackCount = -1
    if m.video.HasField("availableAudioTracks")
        tracks = m.video.availableAudioTracks
        if Type(tracks) = "roArray" then trackCount = tracks.Count()
    end if
    hasSelection = false
    if m.video.HasField("audioTrack")
        selection = m.video.audioTrack
        if Type(selection) = "String" or Type(selection) = "roString"
            hasSelection = (selection <> "")
        end if
    end if
    summary = "inventory_count=" + trackCount.ToStr() + " selection_reported=" + hasSelection.ToStr()
    if summary = m.lastAudioObservation then return
    m.lastAudioObservation = summary
    LogDiagnostic("AUDIO_NODE", summary)
end sub

sub ShowMenu(message as String)
    m.active = false
    m.video.visible = false
    m.menu.visible = true
    m.status.text = message
    m.menu.SetFocus(true)
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press and key = "back" and m.active
        LogDiagnostic("STOP", "")
        ShowMenu("Detenido por operador")
        m.video.control = "stop"
        return true
    end if
    return false
end function
