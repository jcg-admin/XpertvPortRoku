function CaptionFieldText(value as Dynamic) as String
    valueType = Type(value)
    if valueType = "String" or valueType = "roString" then return value
    return ""
end function

function CaptionTrackId(track as Dynamic) as String
    if Type(track) <> "roAssociativeArray" then return ""
    trackId = CaptionFieldText(track.TrackName)
    if trackId = "" then trackId = CaptionFieldText(track.Track)
    return trackId
end function

function CaptionIdentityCounts(tracks as Object) as Object
    counts = CreateObject("roAssociativeArray")
    counts.SetModeCaseSensitive()
    for each track in tracks
        trackId = CaptionTrackId(track)
        if trackId <> ""
            if not counts.DoesExist(trackId) then counts[trackId] = 0
            counts[trackId] += 1
        end if
    end for
    return counts
end function

function GetSubChoices() as Object
    items = []
    ' El modo del Video refleja también las elecciones del sistema Roku.
    ' Un modo condicional selecciona pista, pero no acredita que sea visible.
    nativeEnabled = SafeStr(m.nativeSubTrack) <> ""
    if m.video <> invalid
        mode = CaptionFieldText(m.video.globalCaptionMode)
        if mode = "Off" then nativeEnabled = false
        if mode = "On" or mode = "Instant replay" or mode = "When mute" then nativeEnabled = true
    end if
    nativeEnabled = m.subLangIdx < 0 and nativeEnabled
    offActive = (m.subLangIdx < 0 and not nativeEnabled)
    items.Push({ kind: "off", label: "Apagados (Off)", active: offActive })
    if m.osdMode = "vod"
        if m.probeTask <> invalid or m.bridgeTask <> invalid or m.vodFallbackTimer <> invalid then return items
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return items
    end if
    if Type(m.vodSubs) = "roArray"
        labelCounts = {}
        for i = 0 to m.vodSubs.Count() - 1
            s = m.vodSubs[i]
            if Type(s) = "roAssociativeArray"
                url = CaptionFieldText(s.url)
                if url <> ""
                    label = LangName(CaptionFieldText(s.lang)) + " (SRT)"
                    if not labelCounts.DoesExist(label) then labelCounts[label] = 0
                    labelCounts[label]++
                    items.Push({
                        kind: "srt",
                        idx: i,
                        url: url,
                        label: label,
                        pending: (m.subLangIdx = i and m.srtTask <> invalid),
                        active: (m.subLangIdx = i)
                    })
                end if
            end if
        end for
        ' Identifica pistas de un mismo idioma sin divulgar la URL.
        for each item in items
            if item.kind = "srt"
                if labelCounts[item.label] > 1 then item.label += " · Pista " + (item.idx + 1).ToStr()
                if item.pending then item.label += " · Cargando…"
            end if
        end for
    end if
    st = invalid
    if m.video <> invalid then st = m.video.availableSubtitleTracks
    if Type(st) = "roArray"
        nIdx = 0
        identityCounts = CaptionIdentityCounts(st)
        effectiveTrack = CaptionFieldText(m.video.currentSubtitleTrack)
        for each t in st
            if Type(t) = "roAssociativeArray"
                tid = CaptionTrackId(t)
                if tid <> "" and identityCounts[tid] = 1
                    desc = CaptionFieldText(t.Description)
                    if desc = "" then desc = CaptionFieldText(t.Name)
                    lang = CaptionFieldText(t.Language)
                    lbl = ""
                    if lang <> "" then lbl = LangName(lang)
                    if desc <> "" and LCase(desc) <> LCase(lbl)
                        if lbl <> "" then lbl = lbl + " (" + desc + ")" else lbl = desc
                    end if
                    if lbl = "" then lbl = "CC " + (nIdx + 1).ToStr()
                    items.Push({
                        kind: "native",
                        trackId: tid,
                        label: lbl + " (CC)",
                        active: (nativeEnabled and effectiveTrack = tid)
                    })
                    nIdx = nIdx + 1
                end if
            end if
        end for
    end if
    return items
end function

sub ApplySubChoice(it as Object)
    if it = invalid or m.video = invalid then return
    if m.osdMode = "vod" and (it.kind = "native" or it.kind = "srt")
        if m.probeTask <> invalid or m.bridgeTask <> invalid or m.vodFallbackTimer <> invalid then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return
    end if
    if m.osdMode = "vod" and it.kind = "srt"
        ' Una fila de otro título no es dueña de la pista ni del Video actual.
        idxType = Type(it.idx)
        if idxType <> "Integer" and idxType <> "roInt" and idxType <> "LongInteger" and idxType <> "roLongInteger" then return
        if Type(m.vodSubs) <> "roArray" then return
        if it.idx < 0 or it.idx >= m.vodSubs.Count() then return
        current = m.vodSubs[it.idx]
        if Type(current) <> "roAssociativeArray" then return
        urlType = Type(current.url)
        if urlType <> "String" and urlType <> "roString" then return
        if current.url = "" or current.url <> it.url then return
    end if
    if it.kind = "off"
        m.subLangIdx = -1
        m.nativeSubTrack = ""
        SubOff()
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        FlashAV("Subtítulos: Apagados")
    else if it.kind = "srt"
        m.nativeSubTrack = ""
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        m.subLangIdx = it.idx
        FlashAV("Cargando subtítulos: " + SafeStr(it.label))
        LoadSub(SafeStr(it.url))
    else if it.kind = "native" and CaptionFieldText(it.trackId) <> ""
        tracks = m.video.availableSubtitleTracks
        if Type(tracks) <> "roArray" or not m.video.HasField("subtitleTrack") then return
        requested = CaptionFieldText(it.trackId)
        counts = CaptionIdentityCounts(tracks)
        if not counts.DoesExist(requested) or counts[requested] <> 1 then return
        SubOff()
        m.subLangIdx = -1
        m.nativeSubTrack = requested
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "On"
        m.video.subtitleTrack = requested
        prefix = "Subtítulos: "
        if CaptionFieldText(m.video.currentSubtitleTrack) <> requested then prefix = "Subtítulos solicitados: "
        FlashAV(prefix + SafeStr(it.label))
    end if
end sub


sub OnCaptionProjectionChanged(event as Object)
    if m.osdMode <> "vod" or m.menuOpen <> true then return
    state = m.vodPlaybackState
    if state = "PLAYBACK_FAILED" or state = "PLAYBACK_CANCELLED" or state = "PLAYBACK_FINISHED" then return
    if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return
    if m.video = invalid or m.video.content = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    field = LCase(event.GetField())
    hasEpoch = false
    if field = "currentsubtitletrack"
        hasEpoch = m.currentSubtitleTrackHasNoticeEpoch = true
    else if field = "globalcaptionmode"
        hasEpoch = m.globalCaptionModeHasNoticeEpoch = true
    else
        return
    end if
    if hasEpoch
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    ' Se actualiza la selección informada, no la visibilidad de un cuadro.
    if CaptionFieldText(event.GetData()) <> CaptionFieldText(m.video[field]) then return
    RenderPlayerMenu()
end sub
