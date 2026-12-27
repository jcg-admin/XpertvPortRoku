function GetSubChoices() as Object
    items = []
    offActive = (m.subLangIdx < 0 and SafeStr(m.nativeSubTrack) = "")
    items.Push({ kind: "off", label: "Apagados (Off)", active: offActive })
    if m.vodSubs <> invalid and m.vodSubs.Count() > 0 and (m.osdMode <> "vod" or (m.probeTask = invalid and m.bridgeTask = invalid))
        for i = 0 to m.vodSubs.Count() - 1
            s = m.vodSubs[i]
            items.Push({
                kind: "srt",
                idx: i,
                url: SafeStr(s.url),
                label: LangName(SafeStr(s.lang)) + " (SRT)",
                active: (m.subLangIdx = i)
            })
        end for
    end if
    st = invalid
    if m.video <> invalid then st = m.video.availableSubtitleTracks
    if st <> invalid and st.Count() > 0
        nIdx = 0
        nativeTrackIds = CreateObject("roAssociativeArray")
        nativeTrackIds.SetModeCaseSensitive()
        for each t in st
            tid = SafeStr(t.TrackName)
            if tid = "" then tid = SafeStr(t.Track)
            if tid <> "" and not nativeTrackIds.DoesExist(tid)
                nativeTrackIds[tid] = true
                desc = SafeStr(t.Description)
                if desc = "" then desc = SafeStr(t.Name)
                lang = SafeStr(t.Language)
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
                    active: (m.nativeSubTrack = tid)
                })
                nIdx = nIdx + 1
            end if
        end for
    end if
    return items
end function

sub ApplySubChoice(it as Object)
    if it = invalid then return
    if it.kind = "off"
        m.subLangIdx = -1
        m.nativeSubTrack = ""
        SubOff()
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        FlashAV("Subtítulos: Apagados")
    else if it.kind = "srt"
        if m.osdMode = "vod" and (m.probeTask <> invalid or m.bridgeTask <> invalid) then return
        m.nativeSubTrack = ""
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        m.subLangIdx = it.idx
        FlashAV("Subtítulos: " + SafeStr(it.label))
        LoadSub(SafeStr(it.url))
    else if it.kind = "native" and SafeStr(it.trackId) <> ""
        SubOff()
        m.subLangIdx = -1
        m.nativeSubTrack = SafeStr(it.trackId)
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "On"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = m.nativeSubTrack
        FlashAV("Subtítulos: " + SafeStr(it.label))
    end if
end sub
