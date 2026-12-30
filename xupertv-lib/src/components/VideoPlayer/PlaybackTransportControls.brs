sub OnTransport(event as Object)
    cmd = event.GetData()
    rendererState = invalid
    hasContent = false
    if m.video <> invalid
        rendererState = m.video.state
        hasContent = m.video.content <> invalid
    end if
    pending = m.osdMode = "vod" and m.vodIgnoreTerminal = true and m.vodSourceInstalled = false
    if cmd = "playpause"
        if not TogglePlaybackPause(m.video, m.osdMode, pending, true) then return
    else if not PlaybackTransportAdmitted(cmd, m.osdMode, pending, hasContent, rendererState)
        return
    else if cmd = "cyclesub"
        CycleSub()
    else if cmd = "seekfwd" or cmd = "seekback"
        if cmd = "seekfwd" then SeekBy(15) else SeekBy(-15)
    else if cmd = "sublater"
        NudgeSub(0.5)
    else if cmd = "subearlier"
        NudgeSub(-0.5)
    end if
    if not m.menuOpen then ShowOSD()
end sub
function TogglePlaybackPause(video as Dynamic, mode as Dynamic, pending as Boolean, feedback as Boolean) as Boolean
    if video = invalid then return false
    state = video.state
    if not PlaybackTransportAdmitted("playpause", mode, pending, video.content <> invalid, state) then return false
    m.uiPaused = state <> "paused"
    if m.uiPaused
        video.control = "pause"
        if feedback then FlashAV("Pausa")
    else
        video.control = "resume"
        if feedback then FlashAV("Reproduciendo")
    end if
    return true
end function
function PlaybackTransportAdmitted(cmd as Dynamic, mode as Dynamic, pending as Boolean, hasContent as Boolean, state as Dynamic) as Boolean
    seek = cmd = "seekfwd" or cmd = "seekback"
    ' Los subtítulos pertenecen al título y no al Video en transición.
    if cmd <> "playpause" and not seek then return true
    if pending or not hasContent or (seek and mode <> "vod") then return false
    return state <> "error" and state <> "stopped" and state <> "stopping" and state <> "finished" and state <> "closed"
end function
sub NudgeSub(delta as Float)
    m.subOffset = m.subOffset + delta
    RenderSubAt(SubtitlePosition())
    sign = "+"
    if m.subOffset < 0 then sign = ""
    FlashAV("Sub sync: " + sign + Str(m.subOffset).Trim() + "s")
end sub
sub SeekBy(secs as Integer)
    posn = m.video.position
    if posn = invalid then posn = 0
    target = posn + secs
    if target < 0 then target = 0
    SyncVodDurationFromVideo()
    if m.vodDuration > 0
        lastSafePosition = m.vodDuration - 2
        if lastSafePosition < 0 then lastSafePosition = 0
        ' Un avance al final no debe devolver la reproducción hacia atrás.
        if secs > 0 and posn >= lastSafePosition then return
        if target > lastSafePosition then target = lastSafePosition
    end if
    ' Un destino idéntico no reemplaza la reanudación ni el intento actual.
    if target = posn then return
    m.vodRetrySeek = invalid
    if m.osdMode = "vod" and m.vodWatchTimer <> invalid
        if m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
            if m.vodWatchTimer.watchKind = "buffering"
                m.vodRebufferPosition = posn
                m.vodRebufferSeekTarget = target
                m.vodRebufferSeekSample = invalid
            else if m.vodWatchTimer.watchKind = "startup"
                ' La decisión manual reemplaza una reanudación aún no ejecutada.
                m.pendingVodSeek = 0
                m.vodStartupSeekAnchor = target
                m.vodStartupSeekOrigin = posn
                m.vodStartupSeekSample = invalid
            end if
        end if
    end if
    m.vodAltProbeProgress = invalid
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    m.video.seek = target
    ' La barra lee la posicion observada por Video, no el destino solicitado.
end sub
