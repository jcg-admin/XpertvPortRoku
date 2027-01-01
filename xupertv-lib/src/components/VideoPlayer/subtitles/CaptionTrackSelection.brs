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

function CaptionRendererRetired() as Boolean
    ' Video puede terminar antes del aviso al controlador.
    if m.osdMode = "vod"
        state = m.vodPlaybackState
        if state = "PLAYBACK_FAILED" or state = "PLAYBACK_FINISHED" or state = "PLAYBACK_CANCELLED" then return true
    end if
    if m.video = invalid then return false
    state = m.video.state
    return state = "error" or state = "finished" or state = "stopped"
end function

function GetSubChoices() as Object
    items = []
    ' El modo del Video refleja también las elecciones del sistema Roku.
    ' Un modo condicional selecciona pista, pero no acredita que sea visible.
    mode = ""
    nativeEnabled = SafeStr(m.nativeSubTrack) <> ""
    if m.video <> invalid
        mode = CaptionFieldText(m.video.globalCaptionMode)
        if mode = "Off" then nativeEnabled = false
        if mode = "On" or mode = "Instant replay" or mode = "When mute" then nativeEnabled = true
    end if
    nativeEnabled = m.subLangIdx < 0 and nativeEnabled
    offActive = (m.subLangIdx < 0 and not nativeEnabled)
    offConfirmed = m.subLangIdx < 0 and mode = "Off"
    offRequested = offActive and m.captionOffRequested = true
    offLabel = "Apagados (Off)"
    if m.osdMode = "vod" and not offConfirmed then offLabel = "Apagar subtítulos"
    items.Push({ kind: "off", label: offLabel, active: offActive,
        offConfirmed: offConfirmed, offRequested: offRequested })
    if CaptionRendererRetired() then return items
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
        nativeLabelCounts = {}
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
                    lbl += " (CC)"
                    if not nativeLabelCounts.DoesExist(lbl) then nativeLabelCounts[lbl] = 0
                    nativeLabelCounts[lbl]++
                    items.Push({
                        kind: "native",
                        trackId: tid,
                        label: lbl,
                        active: (nativeEnabled and effectiveTrack = tid)
                    })
                    nIdx = nIdx + 1
                end if
            end if
        end for
        ordinal = 0
        for each item in items
            if item.kind = "native"
                ordinal++
                if nativeLabelCounts[item.label] > 1 then item.label += " · Pista " + ordinal.ToStr()
            end if
        end for
    end if
    return items
end function

sub ApplySubChoice(it as Object)
    if it = invalid or m.video = invalid then return
    if CaptionRendererRetired() then return
    if m.osdMode = "vod" and m.vodPlaybackCatalogContext <> invalid
        if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext() then return
    end if
    if m.osdMode = "vod" and (it.kind = "native" or it.kind = "srt")
        if m.probeTask <> invalid or m.bridgeTask <> invalid or m.vodFallbackTimer <> invalid then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return
    end if
    selectedIndex = it.idx
    if m.osdMode = "vod" and it.kind = "srt"
        ' Una fila de otro título no es dueña de la pista ni del Video actual.
        idxType = LCase(Type(it.idx))
        if idxType <> "integer" and idxType <> "roint" and idxType <> "rointeger" and idxType <> "longinteger" and idxType <> "rolonginteger" then return
        if Type(m.vodSubs) <> "roArray" then return
        numericIndex# = it.idx
        if not (numericIndex# >= 0# and numericIndex# < m.vodSubs.Count()) then return
        canonicalIndex% = numericIndex#
        if canonicalIndex% <> numericIndex# then return
        selectedIndex = canonicalIndex%
        current = m.vodSubs[selectedIndex]
        if Type(current) <> "roAssociativeArray" then return
        urlType = Type(current.url)
        if urlType <> "String" and urlType <> "roString" then return
        if current.url = "" or current.url <> it.url then return
    end if
    if it.kind = "off"
        if m.vodWatchAttemptScope <> invalid then RememberDurableCaptionManual("off")
        m.captionOffRequested = true
        m.nativeCaptionPreference = invalid
        m.subLangIdx = -1
        m.nativeSubTrack = ""
        SubOff()
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        FlashAV("Subtítulos: Apagados")
    else if it.kind = "srt"
        if m.vodWatchAttemptScope <> invalid then RememberDurableCaptionManual("srt")
        m.captionOffRequested = false
        m.nativeCaptionPreference = invalid
        m.nativeSubTrack = ""
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        m.subLangIdx = selectedIndex
        FlashAV("Cargando subtítulos: " + SafeStr(it.label))
        LoadSub(SafeStr(it.url))
    else if it.kind = "native" and CaptionFieldText(it.trackId) <> ""
        tracks = m.video.availableSubtitleTracks
        if Type(tracks) <> "roArray" or not m.video.HasField("subtitleTrack") then return
        requested = CaptionFieldText(it.trackId)
        counts = CaptionIdentityCounts(tracks)
        if not counts.DoesExist(requested) or counts[requested] <> 1 then return
        if m.vodWatchAttemptScope <> invalid then RememberDurableCaptionManual("native")
        SubOff()
        m.subLangIdx = -1
        m.captionOffRequested = false
        m.nativeSubTrack = requested
        if m.osdMode = "vod" and m.top <> invalid then RememberNativeCaptionRequest(requested)
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "On"
        m.video.subtitleTrack = requested
        prefix = "Subtítulos: "
        if CaptionFieldText(m.video.currentSubtitleTrack) <> requested then prefix = "Subtítulos solicitados: "
        FlashAV(prefix + SafeStr(it.label))
    end if
end sub


sub OnCaptionProjectionChanged(event as Object)
    if m.osdMode <> "vod" then return
    if m.vodPlaybackCatalogContext <> invalid
        if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext() then return
    end if
    if CaptionRendererRetired() then return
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
    else if field = "availablesubtitletracks"
        hasEpoch = m.availableSubtitleTracksHasNoticeEpoch = true
    else
        return
    end if
    if hasEpoch
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    ' Se actualiza la selección informada, no la visibilidad de un cuadro.
    if field <> "availablesubtitletracks"
        if CaptionFieldText(event.GetData()) <> CaptionFieldText(m.video[field]) then return
    end if
    if field = "globalcaptionmode" and (m.video.globalCaptionMode = "On" or m.video.globalCaptionMode = "Instant replay" or m.video.globalCaptionMode = "When mute")
        m.captionOffRequested = false
        external = m.externalSubtitleRequest
        if external <> invalid and external.durable = true
            ' La elección del sistema puede retirar un overlay restaurado.
            m.subLangIdx = -1
            SubOff()
        end if
    end if
    if m.nativeCaptionPreference <> invalid
        if field = "currentsubtitletrack"
            preference = m.nativeCaptionPreference
            if preference.confirmed = true and OwnsNativeCaptionPreference(preference) and preference.attempt = m.audioMenuPlaybackSerial
                requested = CaptionFieldText(m.video.subtitleTrack)
                current = CaptionFieldText(m.video.currentSubtitleTrack)
                if requested <> "" and requested = current and requested <> preference.trackId
                    tracks = m.video.availableSubtitleTracks
                    if Type(tracks) = "roArray"
                        counts = CaptionIdentityCounts(tracks)
                        if counts.DoesExist(requested) and counts[requested] = 1
                            if m.nativeSubTrack = preference.trackId then m.nativeSubTrack = ""
                            m.nativeCaptionPreference = invalid
                            if m.vodWatchAttemptScope <> invalid then RememberDurableCaptionManual("system")
                        end if
                    end if
                end if
            end if
            ' El aviso efectivo no confirma una solicitud sustituida, ni
            ' una selección nativa apagada o reemplazada por el overlay.
            if m.nativeCaptionPreference <> invalid and m.subLangIdx < 0
                mode = CaptionFieldText(m.video.globalCaptionMode)
                nativeEnabled = mode = "On" or mode = "Instant replay" or mode = "When mute"
                if nativeEnabled and CaptionFieldText(m.video.subtitleTrack) = m.nativeCaptionPreference.trackId then ConfirmNativeCaptionPreference()
            end if
        end if
        if field = "globalcaptionmode" and m.video.globalCaptionMode = "Off" then m.nativeCaptionPreference = invalid
        if field = "availablesubtitletracks" and hasEpoch and m.nativeCaptionPreference <> invalid
            preference = m.nativeCaptionPreference
            mode = CaptionFieldText(m.video.globalCaptionMode)
            nativeEnabled = mode = "On" or mode = "Instant replay" or mode = "When mute"
            ' Un inventario posterior puede acreditar el idioma del ID efectivo.
            ' No confirmar si se apagó CC, se eligió SRT o cambió la solicitud.
            if preference.confirmed <> true and nativeEnabled and m.subLangIdx < 0
                if CaptionFieldText(m.video.subtitleTrack) = preference.trackId then ConfirmNativeCaptionPreference()
            end if
            RestoreNativeCaptionPreference()
        end if
    end if
    if field = "availablesubtitletracks" and hasEpoch and m.vodWatchAttemptScope <> invalid then RestoreDurableNativeCaptionPreference()
    if m.menuOpen = true then RenderPlayerMenu()
end sub

function NativeCaptionLanguageIdentity(value as Dynamic) as String
    language = LCase(CaptionFieldText(value).Trim())
    if language = "" or language = "und" then return ""
    tag = CreateObject("roRegex", "^[a-z]{2,3}(-[a-z0-9]{2,8})*$", "")
    if not tag.IsMatch(language) then return ""
    aliases = {"es":"spa","esp":"spa","en":"eng","fr":"fra","fre":"fra","de":"deu","ger":"deu","pt":"por","ja":"jpn"}
    ' Normalizar sólo el idioma primario conserva la región del proveedor.
    primary = language.Split("-")[0]
    if primary = "und" then return ""
    if aliases.DoesExist(primary) then language = aliases[primary] + Mid(language, Len(primary) + 1)
    return language
end function

sub RememberNativeCaptionRequest(requested as String)
    m.nativeCaptionPreference = invalid
    if m.osdMode <> "vod" or m.top = invalid or m.video = invalid then return
    if m.top.vodContentId = invalid or m.top.vodContentId = "" then return
    tracks = m.video.availableSubtitleTracks
    if Type(tracks) <> "roArray" then return
    language = ""
    count = 0
    for each track in tracks
        if CaptionTrackId(track) = requested
            count += 1
            language = NativeCaptionLanguageIdentity(track.Language)
        end if
    end for
    if count <> 1 or language = "" then return
    m.nativeCaptionPreference = {generation:m.vodGen,contentId:m.top.vodContentId,
        seriesId:m.top.vodSeriesContentId,attempt:m.audioMenuPlaybackSerial,
        trackId:requested,language:language,confirmed:false,scope:m.vodWatchAttemptScope,catalogContext:m.vodPlaybackCatalogContext}
    ConfirmNativeCaptionPreference()
end sub

function OwnsNativeCaptionPreference(preference as Object) as Boolean
    if m.osdMode <> "vod" or m.top = invalid or m.video = invalid then return false
    if m.top.vodContentId = invalid or m.top.vodContentId = "" then return false
    if preference.scope <> invalid
        if preference.scope <> m.vodWatchAttemptScope or preference.scope <> CurrentWatchScope() then return false
    end if
    if preference.catalogContext <> invalid
        if preference.catalogContext <> m.vodPlaybackCatalogContext or preference.catalogContext <> CurrentPortalCatalogContext() then return false
    end if
    return preference.generation = m.vodGen and preference.contentId = m.top.vodContentId and preference.seriesId = m.top.vodSeriesContentId
end function

sub ConfirmNativeCaptionPreference()
    preference = m.nativeCaptionPreference
    if preference = invalid or not OwnsNativeCaptionPreference(preference) then return
    if preference.attempt <> m.audioMenuPlaybackSerial then return
    current = CaptionFieldText(m.video.currentSubtitleTrack)
    if current <> preference.trackId then return
    tracks = m.video.availableSubtitleTracks
    if Type(tracks) <> "roArray" then return
    count = 0
    language = ""
    for each track in tracks
        if CaptionTrackId(track) = current
            count += 1
            language = NativeCaptionLanguageIdentity(track.Language)
        end if
    end for
    if count = 1 and language = preference.language then preference.confirmed = true
end sub

sub RestoreNativeCaptionPreference()
    preference = m.nativeCaptionPreference
    if preference = invalid or not OwnsNativeCaptionPreference(preference) then return
    if preference.confirmed <> true or preference.attempt = m.audioMenuPlaybackSerial or m.subLangIdx >= 0 then return
    if m.vodSourceInstalled <> true or not m.video.HasField("subtitleTrack") then return
    ' La elección del sistema tiene autoridad: no reactivar ni cambiar
    ' el modo al restaurar una pista seleccionada en este título.
    mode = CaptionFieldText(m.video.globalCaptionMode)
    if mode <> "On" and mode <> "Instant replay" and mode <> "When mute" then return
    tracks = m.video.availableSubtitleTracks
    if Type(tracks) <> "roArray" then return
    candidate = ""
    matches = 0
    for each track in tracks
        tid = CaptionTrackId(track)
        if tid <> "" and NativeCaptionLanguageIdentity(track.Language) = preference.language
            candidate = tid
            matches += 1
        end if
    end for
    if matches <> 1 then return
    counts = CaptionIdentityCounts(tracks)
    if counts[candidate] <> 1 then return
    preference.attempt = m.audioMenuPlaybackSerial
    preference.trackId = candidate
    m.nativeSubTrack = candidate
    if CaptionFieldText(m.video.currentSubtitleTrack) <> candidate then m.video.subtitleTrack = candidate
end sub

sub RememberDurableCaptionManual(kind as String)
    owner = CurrentVodTrackOwner()
    if owner = invalid then return
    owner.kind = kind
    m.nativeCaptionManualOwner = owner
end sub

sub RestoreDurableNativeCaptionPreference()
    owner = CurrentVodTrackOwner()
    if owner = invalid or m.subLangIdx <> -1 or m.captionOffRequested = true then return
    manual = m.nativeCaptionManualOwner
    if manual <> invalid
        if manual.scope = owner.scope and manual.generation = owner.generation and manual.contentId = owner.contentId and manual.seriesId = owner.seriesId then return
    end if
    prior = m.nativeCaptionPreference
    if prior <> invalid and OwnsNativeCaptionPreference(prior)
        if prior.durable <> true or prior.attempt = owner.attempt then return
    end if
    mode = CaptionFieldText(m.video.globalCaptionMode)
    if mode <> "On" and mode <> "Instant replay" and mode <> "When mute" then return
    if not m.video.HasField("subtitleTrack") then return
    record = ReadOwnedVodTrackRecord(owner)
    if record = invalid or record.subtitleMode <> "language" or record.subtitleLanguage = invalid then return
    tracks = m.video.availableSubtitleTracks
    if Type(tracks) <> "roArray" then return
    candidate = ""
    count = 0
    for each track in tracks
        tid = CaptionTrackId(track)
        if tid <> "" and NativeCaptionLanguageIdentity(track.Language) = record.subtitleLanguage
            candidate = tid
            count += 1
        end if
    end for
    if count <> 1 then return
    counts = CaptionIdentityCounts(tracks)
    if counts[candidate] <> 1 or not SameWatchAttempt(owner,CurrentVodTrackOwner()) or owner.catalogContext <> m.vodPlaybackCatalogContext then return
    owner.trackId = candidate
    owner.language = record.subtitleLanguage
    owner.confirmed = false
    owner.durable = true
    m.nativeCaptionPreference = owner
    m.nativeSubTrack = candidate
    m.video.subtitleTrack = candidate
    ConfirmNativeCaptionPreference()
end sub
