sub OnTransport(event as Object)
    if m.top <> invalid and m.top.displayMode = "vod-mini" then return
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
        stepSeconds = SeekIntervalPreference()
        if cmd = "seekfwd" then SeekBy(stepSeconds) else SeekBy(-stepSeconds)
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
    if mode = "vod"
        if state <> "playing" and state <> "paused" and state <> "buffering" then return false
        now = CreateObject("roDateTime").AsSeconds()
        intent = m.vodPauseIntent
        if intent <> invalid
            current = intent.generation = m.vodGen and intent.attempt = m.audioMenuPlaybackSerial
            if current and now >= intent.issuedAt and now - intent.issuedAt < 3 and state <> intent.expected then return false
            m.vodPauseIntent = invalid
        end if
        expected = "paused"
        command = "pause"
        if state = "paused"
            if m.vodDeferredSourceChoice <> invalid
                if ResumeDeferredVodSourceChoice() then return true
                FlashAV("Cambio no disponible")
                if m.video = invalid then return false
                if not video.IsSameNode(m.video) then return false
                if video.state <> "paused" or video.content = invalid or m.vodSourceInstalled <> true or VodMenuSourcePending() then return false
            end if
            expected = "playing"
            command = "resume"
        end if
        ' La orden no cambia el icono confirmado ni anuncia éxito antes del aviso.
        m.vodPauseIntent = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, expected:expected, issuedAt:now, feedback:feedback}
        video.control = command
        return true
    end if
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
    ' No reemplazar progreso o recuperación antes de que el Video esté establecido.
    if seek then return state = "playing" or state = "paused" or state = "buffering"
    return state <> "error" and state <> "stopped" and state <> "stopping" and state <> "finished" and state <> "closed"
end function
sub NudgeSub(delta as Float)
    SetLocalSubtitleOffset(m.subOffset + delta)
end sub
sub SeekBy(secs as Integer)
    posn = m.video.position
    if posn = invalid then return
    base = posn
    prior = invalid
    now = CreateObject("roDateTime").AsSeconds()
    if m.vodManualSeek <> invalid
        pending = m.vodManualSeek
        owned = m.osdMode = "vod" and m.vodSourceInstalled = true and pending.generation = m.vodGen and pending.attempt = m.audioMenuPlaybackSerial
        current = owned and now >= pending.issuedAt and now - pending.issuedAt < 3
        arrived = false
        if Abs(posn - pending.target) <= 2
            if pending.target > pending.origin and posn > pending.origin then arrived = true
            if pending.target < pending.origin and posn < pending.origin then arrived = true
        end if
        if current and not arrived
            prior = pending
            base = pending.target
        else
            if owned
                m.vodPostSeekSample = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:posn}
            end if
            m.vodManualSeek = invalid
        end if
    end if
    target = base + secs
    if target < 0 then target = 0
    SyncVodDurationFromVideo()
    if m.vodDuration > 0
        lastSafePosition = m.vodDuration - 2
        if lastSafePosition < 0 then lastSafePosition = 0
        ' Un avance al final no debe devolver la reproducción hacia atrás.
        if secs > 0 and base >= lastSafePosition then return
        if target > lastSafePosition then target = lastSafePosition
    end if
    ' Un destino idéntico no reemplaza la reanudación ni el intento actual.
    if target = base then return
    if target = posn and prior = invalid then return
    if m.vodNextEpisodeProjectionEnabled = true then ClearVodNearEndNotice()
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
    m.vodPostSeekSample = invalid
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    if m.osdMode = "vod" and m.vodSourceInstalled = true
        m.vodManualSeek = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, origin:posn, target:target, issuedAt:now}
    end if
    if m.vodSeekBubble <> invalid then StartVodSeekIntent(posn, target)
    m.video.seek = target
    ' La barra lee la posicion observada por Video, no el destino solicitado.
end sub

sub StartVodSeekIntent(origin as Dynamic, target as Dynamic)
    ClearVodSeekIntent()
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true or m.menuOpen = true then return
    if m.video = invalid or m.video.content = invalid or m.video.position = invalid then return
    if m.video.state <> "playing" and m.video.state <> "paused" and m.video.state <> "buffering" then return
    if m.vodDuration = invalid or m.vodDuration <= 0 then return
    if target < 0 or target > m.vodDuration then return
    if m.vodSeekLbl = invalid then return
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return
    timer.duration = 3.0
    timer.repeat = false
    if not timer.ObserveField("fire", "OnVodSeekIntentExpiry") then return
    m.vodSeekTimer = timer
    m.vodSeekIntent = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial,
        origin:origin, target:target}
    centerX = 428 + Int(1112 * target / m.vodDuration)
    bubbleX = centerX - 110
    if bubbleX < 428 then bubbleX = 428
    if bubbleX > 1320 then bubbleX = 1320
    m.vodSeekBubble.translation = [bubbleX, 778]
    m.vodSeekLbl.text = "Destino " + FmtTime(Int(target))
    m.vodSeekBubble.visible = true
    timer.control = "start"
end sub

sub ClearVodSeekIntent()
    retiring = m.vodSeekTimer
    m.vodSeekIntent = invalid
    m.vodSeekTimer = invalid
    if m.vodSeekBubble <> invalid then m.vodSeekBubble.visible = false
    if retiring <> invalid
        retiring.UnobserveField("fire")
        retiring.control = "stop"
    end if
end sub

sub OnVodSeekIntentExpiry(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodSeekTimer = invalid then return
    if not timer.IsSameNode(m.vodSeekTimer) then return
    ClearVodSeekIntent()
end sub
