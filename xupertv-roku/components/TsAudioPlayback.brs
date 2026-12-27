sub StartTsAudioProxy(url as String, headers as Dynamic, audioInfo as String, targetIdx as Integer)
    StopTsProxy()
    t = CreateObject("roSGNode", "TsAudioProxy")
    if t = invalid
        PlayUrl(url, headers, false, "ts")
        return
    end if
    t.generation = m.vodGen
    t.srcUrl = url
    t.headers = headers
    t.audioInfo = audioInfo
    t.targetAudioIdx = targetIdx
    t.ObserveField("ready", "OnTsProxyReady")
    t.ObserveField("error", "OnTsProxyError")
    t.ObserveField("detectedTracksJson", "OnTsProxyTracks")
    m.tsProxyTask = t
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    t.control = "RUN"
end sub
sub StopTsProxy()
    retiringTask = m.tsProxyTask
    m.tsProxyTask = invalid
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
    pUrl = SafeStr(src.proxyUrl)
    if pUrl <> ""
        PlayUrl(pUrl, invalid, false, "ts")
    end if
end sub
sub OnTsProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    print "[XuperTsProxy] Fallback directo error="; SafeStr(event.GetData())
    StopTsProxy()
    m.tsActiveAudioIdx = 0
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.manualAudioSet = false
    if SafeStr(m.vodDirectUrl) <> "" then PlayUrl(m.vodDirectUrl, m.vodDirectHeaders, false, "ts")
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
