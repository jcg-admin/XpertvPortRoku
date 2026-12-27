sub OnAvailableAudioTracks(event as Object)
    if m.osdMode = "vod" and m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return
    ' Una notificación en cola puede llegar después de retirar el contenido.
    if m.video = invalid or m.video.content = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    if m.audioTracksHaveNoticeEpoch = true
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    AutoSelectSpanishAudio()
    if m.menuOpen then RenderPlayerMenu()
end sub
sub AutoSelectSpanishAudio()
    if m.osdMode = "vod" and m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return
    if m.video = invalid or m.video.content = invalid then return
    if m.manualAudioSet = true or m.autoAudioPicked = true then return
    at = m.video.availableAudioTracks
    if at = invalid or at.Count() = 0 then return
    ' La lista puede crecer después del primer aviso.
    if at.Count() = 1 then return
    bestTid = ""
    bestRank = 999
    curTid = GetActiveAudioTrackId()
    varTokens = invalid
    for i = 0 to at.Count() - 1
        t = at[i]
        tid = NativeAudioTrackId(t)
        lang = SafeStr(t.Language)
        tName = SafeStr(t.Name)
        desc = SafeStr(t.Description)
        r1 = AudioTokenPenalty(lang)
        r2 = AudioTokenPenalty(tName)
        r3 = AudioTokenPenalty(desc)
        rank = r1
        unknownLanguage = lang.Trim() = "" or LCase(lang.Trim()) = "und"
        ' La etiqueta describe la pista; no anula su idioma explícito.
        if unknownLanguage
            if r2 < rank then rank = r2
            if r3 < rank then rank = r3
        else if r1 = 50
            if r2 = 0 or r3 = 0
                rank = 0
            else if r2 = 200 or r3 = 200
                rank = 200
            end if
        end if
        if rank = 1000 and unknownLanguage and m.vodVariants <> invalid and m.vodVariants.Count() > 0
            if varTokens = invalid then varTokens = VodVariantAudioTokens()
            if at.Count() = varTokens.Count() then rank = AudioTokenPenalty(varTokens[i])
        end if
        ' Solo auto-seleccionar si la pista es español/latino/castellano (<= 200)
        if tid <> "" and rank <= 200 and (rank < bestRank or (rank = bestRank and tid = curTid))
            bestRank = rank
            bestTid = tid
        end if
    end for
    if bestTid = "" then return
    m.autoAudioPicked = true
    if bestTid <> curTid
        m.video.audioTrack = bestTid
        print "[XuperAudio] Auto-seleccionado Español track="; bestTid
    end if
end sub
