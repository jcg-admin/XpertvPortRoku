sub OnTransport(event as Object)
    cmd = event.GetData()
    if m.osdMode = "vod" and m.vodIgnoreTerminal = true and m.vodSourceInstalled = false
        if cmd = "playpause" or cmd = "seekfwd" or cmd = "seekback" then return
    end if
    if cmd = "cyclesub"
        CycleSub()
    else if cmd = "playpause"
        if m.video = invalid or m.video.content = invalid then return
        state = m.video.state
        if state = "error" or state = "stopped" or state = "stopping" or state = "finished" or state = "closed" then return
        if state = "paused"
            m.uiPaused = false
            m.video.control = "resume"
            FlashAV("Reproduciendo")
        else
            m.uiPaused = true
            m.video.control = "pause"
            FlashAV("Pausa")
        end if
    else if cmd = "seekfwd" or cmd = "seekback"
        if m.osdMode <> "vod" or m.video = invalid or m.video.content = invalid then return
        if cmd = "seekfwd" then SeekBy(15) else SeekBy(-15)
    else if cmd = "sublater"
        NudgeSub(0.5)
    else if cmd = "subearlier"
        NudgeSub(-0.5)
    end if
    if not m.menuOpen then ShowOSD()
end sub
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
    m.vodRetrySeek = invalid
    if m.osdMode = "vod" and m.vodWatchTimer <> invalid
        if m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
            if m.vodWatchTimer.watchKind = "buffering"
                m.vodRebufferSeekTarget = target
                m.vodRebufferSeekSample = invalid
            else if m.vodWatchTimer.watchKind = "startup" and target <> posn
                ' La decisión manual reemplaza una reanudación aún no ejecutada.
                m.pendingVodSeek = 0
                m.vodStartupSeekAnchor = target
                m.vodStartupSeekOrigin = posn
                m.vodStartupSeekSample = invalid
            end if
        end if
    end if
    if target <> posn then m.vodAltProbeProgress = invalid
    m.video.seek = target
    UpdateVodProgress(target)
    FlashAV(Tern(secs > 0, "Avance +", "Retroceso -") + Abs(secs).ToStr() + "s")
end sub
