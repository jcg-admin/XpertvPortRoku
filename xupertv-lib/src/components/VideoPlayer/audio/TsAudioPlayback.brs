sub StartTsAudioProxy(url as String, headers as Dynamic, audioInfo as String, targetIdx as Integer)
    StopTsProxy()
    t = CreateObject("roSGNode", "TsAudioProxy")
    if t = invalid
        FallBackFromTsProxy(url, headers)
        return
    end if
    t.generation = m.vodGen
    t.srcUrl = url
    t.headers = headers
    t.audioInfo = audioInfo
    t.targetAudioIdx = targetIdx
    m.tsProxyTask = t
    observesReady = t.ObserveField("ready", "OnTsProxyReady")
    observesError = t.ObserveField("error", "OnTsProxyError")
    if not observesReady or not observesError
        FallBackFromTsProxy(url, headers)
        return
    end if
    t.ObserveField("detectedTracksJson", "OnTsProxyTracks")
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    if m.vodWatchdogEnabled = true
        RetireVodWatchdog()
        ArmVodWatchdog("ts_setup")
        if m.vodWatchTimer = invalid
            FallBackFromTsProxy(url, headers)
            return
        end if
    end if
    t.control = "RUN"
end sub
sub StopTsProxy()
    retiringTask = m.tsProxyTask
    m.tsProxyTask = invalid
    m.tsProxyReadyAccepted = false
    if m.vodWatchTimer <> invalid
        if m.vodWatchTimer.watchKind = "ts_setup" then RetireVodWatchdog()
    end if
    if retiringTask = invalid then return
    retiringTask.UnobserveField("ready")
    retiringTask.UnobserveField("error")
    retiringTask.UnobserveField("detectedTracksJson")
    retiringTask.stopReq = true
    retiringTask.control = "STOP"
end sub
sub OnTsProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen or event.GetData() <> true then return
    if m.tsProxyReadyAccepted = true then return
    pUrl = SafeStr(src.proxyUrl)
    if pUrl = ""
        FallBackFromTsProxy(SafeStr(m.vodDirectUrl), m.vodDirectHeaders)
        return
    end if
    m.tsProxyReadyAccepted = true
    if m.vodWatchTimer <> invalid
        if m.vodWatchTimer.watchKind = "ts_setup" then RetireVodWatchdog()
    end if
    PlayUrl(pUrl, invalid, false, "ts")
end sub
sub OnTsProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    FallBackFromTsProxy(SafeStr(m.vodDirectUrl), m.vodDirectHeaders)
end sub
sub FallBackFromTsProxy(url as String, headers as Dynamic)
    StopTsProxy()
    m.tsActiveAudioIdx = 0
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.manualAudioSet = false
    if url <> "" then PlayUrl(url, headers, false, "ts")
end sub
sub OnTsProxyTracks(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    raw = SafeStr(event.GetData())
    ' Una notificación anterior no debe mezclar inventario antiguo con
    ' el índice actual. Los campos de Task no son una transacción nativa.
    currentRaw = src.detectedTracksJson
    if currentRaw = invalid or raw <> currentRaw then return
    if raw = "" then return
    parsed = ParseJson(raw)
    if type(parsed) <> "roArray" then return
    selIdx = src.selectedAudioIdx
    if raw <> src.detectedTracksJson then return
    if selIdx = invalid then return
    if selIdx < -1 or selIdx >= parsed.Count() then return
    m.tsAudioTracks = parsed
    m.tsActiveAudioIdx = selIdx
    if m.menuOpen then RenderPlayerMenu()
end sub
