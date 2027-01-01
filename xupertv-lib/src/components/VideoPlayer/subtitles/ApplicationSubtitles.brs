sub CycleSub()
    if m.osdMode = "vod"
        if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
        if m.vodPlaybackState = "PLAYBACK_PLAYING" and m.video <> invalid
            if m.video.state = "error" or m.video.state = "finished" then return
        end if
        if m.probeTask <> invalid or m.bridgeTask <> invalid or m.vodFallbackTimer <> invalid then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return
    end if
    if m.video = invalid then return
    choices = GetSubChoices()
    if choices.Count() <= 1
        FlashAV("Sin subtítulos")
        return
    end if
    nextIndex = 1
    for index = 1 to choices.Count() - 1
        if choices[index].active = true
            nextIndex = (index + 1) mod choices.Count()
            exit for
        end if
    end for
    ApplySubChoice(choices[nextIndex])
end sub
function CreateSubtitleCache() as Object
    cache = {}
    ' La ruta y la consulta identifican el recurso con su capitalización.
    cache.SetModeCaseSensitive()
    return cache
end function
function SubtitleCacheNow() as Dynamic
    clock = CreateObject("roDateTime")
    if clock = invalid then return invalid
    return clock.AsSeconds()
end function
sub RemoveSubtitleCacheEntry(index as Integer)
    url = m.subCachePolicy.order[index]
    m.subCache.Delete(url)
    m.subCachePolicy.entries.Delete(url)
    m.subCachePolicy.order.Delete(index)
end sub
sub PruneSubtitleCache(now as Dynamic)
    if m.subCachePolicy = invalid
        m.subCache = CreateSubtitleCache()
        m.subCachePolicy = {entries:CreateSubtitleCache(), order:[]}
    end if
    ' Caducidad perezosa: nunca elimina las cues activas del renderer.
    for index = m.subCachePolicy.order.Count() - 1 to 0 step -1
        url = m.subCachePolicy.order[index]
        entry = m.subCachePolicy.entries[url]
        expired = true
        if now <> invalid and entry <> invalid
            expired = now < entry.at or now - entry.at >= 120
        end if
        if expired then RemoveSubtitleCacheEntry(index)
    end for
end sub
function ReadSubtitleCache(url as String, now as Dynamic) as Dynamic
    PruneSubtitleCache(now)
    if not m.subCachePolicy.entries.DoesExist(url) then return invalid
    return m.subCache[url]
end function
sub RememberSubtitleCache(url as String, cues as Object, now as Dynamic)
    PruneSubtitleCache(now)
    ' Si llega una versión nueva, no conservar la entrada anterior del URL.
    for index = m.subCachePolicy.order.Count() - 1 to 0 step -1
        if m.subCachePolicy.order[index] = url then RemoveSubtitleCacheEntry(index)
    end for
    if now = invalid or url = "" or Len(url) > 4096 or cues.Count() > 8192 then return
    textUnits = Len(url)
    for each cue in cues
        if Type(cue) <> "roAssociativeArray" then return
        if Type(cue.t) <> "String" and Type(cue.t) <> "roString" then return
        textUnits += Len(cue.t)
        if textUnits > 262144 then return
    end for
    ' Controles lógicos de tamaño, no mediciones de memoria del dispositivo.
    cueCount = cues.Count()
    totalCues = cueCount
    totalText = textUnits
    for each key in m.subCachePolicy.order
        entry = m.subCachePolicy.entries[key]
        totalCues += entry.cueCount
        totalText += entry.textUnits
    end for
    while m.subCachePolicy.order.Count() >= 4 or totalCues > 8192 or totalText > 262144
        if m.subCachePolicy.order.Count() = 0 then return
        oldest = m.subCachePolicy.entries[m.subCachePolicy.order[0]]
        totalCues -= oldest.cueCount
        totalText -= oldest.textUnits
        RemoveSubtitleCacheEntry(0)
    end while
    m.subCache[url] = cues
    m.subCachePolicy.entries[url] = {at:now, cueCount:cueCount, textUnits:textUnits}
    m.subCachePolicy.order.Push(url)
end sub
sub ResetSubContent()
    m.captionOffRequested = false
    retiringNativeTrack = m.nativeSubTrack
    m.nativeSubTrack = ""
    ' Revoca sólo la pista que este título seleccionó en Video.
    if retiringNativeTrack <> invalid and retiringNativeTrack <> "" and m.video <> invalid
        if m.video.HasField("subtitleTrack") and m.video.subtitleTrack = retiringNativeTrack then m.video.subtitleTrack = ""
    end if
    SubOff()
    m.subLangIdx = -1
    m.subCache = CreateSubtitleCache()
    m.subCachePolicy = invalid
    m.vodSubs = []
end sub
sub SubOff()
    m.externalSubtitleRequest = invalid
    retiringTask = m.srtTask
    m.srtTask = invalid
    if retiringTask <> invalid
        retiringTask.UnobserveField("cues")
        retiringTask.control = "STOP"
    end if
    m.subCues = []
    m.subCueIdx = 0
    m.lastSubtitleTime = invalid
    m.subLabel.text = ""
    m.subShadow.text = ""
    m.subGroup.visible = false
end sub
sub LoadSub(url as String, durable = false as Boolean)
    if m.osdMode = "vod" and m.vodPlaybackCatalogContext <> invalid
        if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext() then return
    end if
    SubOff()
    if url = "" then return
    if m.vodWatchAttemptScope <> invalid then RememberExternalSubtitleResource(url,durable)
    cached = ReadSubtitleCache(url, SubtitleCacheNow())
    if cached <> invalid
        m.subCues = cached
        if m.externalSubtitleRequest <> invalid then m.externalSubtitleRequest.ready = cached.Count() > 0
        m.subGroup.visible = true
        RenderSubAt(SubtitlePosition())
        FlashAV("Subtítulos preparados")
        if m.menuOpen = true then RenderPlayerMenu()
        return
    end if
    task = CreateObject("roSGNode", "SubtitleTask")
    if task = invalid
        m.externalSubtitleRequest = invalid
        m.subLangIdx = -1
        FlashAV("No se pudieron cargar los subtítulos")
        if m.menuOpen = true then RenderPlayerMenu()
        return
    end if
    task.url = url
    if not task.ObserveField("cues", "OnSrtParsed")
        m.externalSubtitleRequest = invalid
        m.subLangIdx = -1
        FlashAV("No se pudieron cargar los subtítulos")
        if m.menuOpen = true then RenderPlayerMenu()
        return
    end if
    m.srtTask = task
    task.control = "RUN"
end sub
sub OnSrtParsed(event as Object)
    if m.srtTask = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.isSameNode(m.srtTask) then return
    ' La descarga pertenece al contexto técnico aunque no exista
    ' un ámbito de persistencia local para recordar su idioma.
    if m.osdMode = "vod" and m.vodPlaybackCatalogContext <> invalid
        if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext()
            m.subLangIdx = -1
            SubOff()
            if m.menuOpen = true then RenderPlayerMenu()
            return
        end if
    end if
    external = m.externalSubtitleRequest
    if external <> invalid
        revokedMode = external.durable = true and m.video <> invalid
        if revokedMode then revokedMode = m.video.globalCaptionMode <> "Off"
        if not OwnsExternalSubtitleResource(external) or src.url <> external.url or revokedMode
            m.subLangIdx = -1
            SubOff()
            if m.menuOpen = true then RenderPlayerMenu()
            return
        end if
    end if
    if m.osdMode = "vod"
        ' El resultado de una descarga propia deja de ser admisible al terminar el Video.
        terminal = m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" or m.vodPlaybackState = "PLAYBACK_CANCELLED"
        ' Video.state puede cambiar antes de que se atienda el aviso terminal.
        ' En recuperación, el renderer anterior no determina el estado del título.
        if m.vodPlaybackState = "PLAYBACK_PLAYING" and m.video <> invalid
            if m.video.state = "error" or m.video.state = "finished" then terminal = true
        end if
        if terminal
            m.subLangIdx = -1
            SubOff()
            return
        end if
    end if
    m.srtTask = invalid
    src.UnobserveField("cues")
    cues = event.GetData()
    ' La propiedad del nodo no convierte un resultado fallido en éxito.
    if Type(cues) <> "roArray" then cues = []
    resultCode = src.resultCode
    if resultCode <> invalid and resultCode <> "" and resultCode <> "ready" then cues = []
    if cues.Count() > 0 then RememberSubtitleCache(src.url, cues, SubtitleCacheNow())
    m.subCues = cues
    m.subCueIdx = 0
    if cues.Count() = 0
        m.externalSubtitleRequest = invalid
        m.subLangIdx = -1
        notice = "Subtítulo vacío"
        if resultCode = "access_denied" then notice = "El servidor no autorizó los subtítulos"
        if resultCode = "transport_error" then notice = "No hubo conexión para cargar los subtítulos"
        if resultCode = "transport_timeout" then notice = "Se agotó la espera de los subtítulos"
        if resultCode = "http_error" then notice = "El servidor no entregó los subtítulos"
        if resultCode = "missing_source" then notice = "No hay una fuente de subtítulos disponible"
        if resultCode = "local_read_error" then notice = "No se pudieron leer los subtítulos descargados"
        if resultCode = "invalid_encoding" then notice = "Codificación de subtítulos no válida"
        if resultCode = "payload_too_large" then notice = "El subtítulo excede el tamaño admitido"
        m.subLabel.text = ""
        m.subShadow.text = ""
        FlashAV(notice)
        m.subGroup.visible = false
        if m.menuOpen = true then RenderPlayerMenu()
        return
    end if
    if m.externalSubtitleRequest <> invalid then m.externalSubtitleRequest.ready = true
    m.subGroup.visible = true
    RenderSubAt(SubtitlePosition())
    FlashAV("Subtítulos preparados")
    if m.menuOpen = true then RenderPlayerMenu()
end sub
function SubtitlePosition() as Dynamic
    if m.video = invalid then return invalid
    return m.video.position
end function
sub RenderSubAt(posn as Dynamic)
    if m.subLangIdx < 0 or m.subCues.Count() = 0 then return
    positionType = LCase(Type(posn))
    validPosition = positionType = "integer" or positionType = "roint" or positionType = "longinteger" or positionType = "rolonginteger" or positionType = "float" or positionType = "rofloat" or positionType = "double" or positionType = "rodouble"
    if validPosition then validPosition = posn >= 0
    if m.osdMode = "vod"
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then validPosition = false
        if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then validPosition = false
        ' Un aviso de descarga/caché no acredita la llegada al destino.
        ' Mantener los cues seleccionados, pero no proyectar el reloj anterior.
        if m.pendingVodSeek <> invalid and m.pendingVodSeek > 0 then validPosition = false
        if m.vodStartupSeekAnchor <> invalid then validPosition = false
        ' El reloj durante carga/búfer o tras aterrizar un seek aún no acredita avance.
        if m.video <> invalid
            state = m.video.state
            if state = "buffering" or state = "stopped" or state = "stopping" or state = "closed" or state = "error" or state = "finished" then validPosition = false
        end if
        if m.vodWatchTimer <> invalid
            watch = m.vodWatchTimer
            if watch.vodGeneration = m.vodGen and watch.playbackAttempt = m.audioMenuPlaybackSerial
                if watch.watchKind = "startup" or watch.watchKind = "buffering" then validPosition = false
            end if
        end if
        if m.vodPostSeekSample <> invalid
            sample = m.vodPostSeekSample
            if sample.generation = m.vodGen and sample.attempt = m.audioMenuPlaybackSerial then validPosition = false
        end if
        if m.vodRetrySeek <> invalid
            retry = m.vodRetrySeek
            if retry.generation = m.vodGen and (retry.attempt = invalid or retry.attempt = m.audioMenuPlaybackSerial) then validPosition = false
        end if
        if m.vodManualSeek <> invalid
            pending = m.vodManualSeek
            if pending.generation = m.vodGen and pending.attempt = m.audioMenuPlaybackSerial then validPosition = false
        end if
        if m.top <> invalid and m.rendererVodTitle <> invalid
            if m.top.vodContentId <> m.rendererVodTitle or m.top.vodSeriesContentId <> m.rendererVodSeries then validPosition = false
        end if
    end if
    if not validPosition
        ' No inventar un reloj inicial ni mantener texto de una posición retirada.
        m.subLabel.text = ""
        m.subShadow.text = ""
        m.subCueIdx = 0
        m.lastSubtitleTime = invalid
        if m.subGroup <> invalid then m.subGroup.visible = false
        return
    end if
    if m.subGroup <> invalid then m.subGroup.visible = true
    look = posn - m.subOffset
    ' Al retroceder, una cue anterior puede solapar a la cue actual.
    if m.lastSubtitleTime <> invalid and look < m.lastSubtitleTime then m.subCueIdx = 0
    m.lastSubtitleTime = look
    if m.subCueIdx > m.subCues.Count() then m.subCueIdx = 0
    if m.subCueIdx < m.subCues.Count()
        if m.subCues[m.subCueIdx].s > look then m.subCueIdx = 0
    end if
    ' El cursor conserva la primera cue aún vigente. Una cue larga puede
    ' contener otras: no avanzar directamente a la última que se proyectó.
    while m.subCueIdx < m.subCues.Count()
        if m.subCues[m.subCueIdx].e > look then exit while
        m.subCueIdx += 1
    end while
    txt = ""
    visibleCount = 0
    i = m.subCueIdx
    while i < m.subCues.Count() and visibleCount < 4
        c = m.subCues[i]
        if look < c.s then exit while
        if look < c.e
            ' El área del reproductor es finita; limitar la composición a
            ' cuatro cues evita crecimiento sin límite en archivos anómalos.
            if txt <> "" then txt += Chr(10)
            txt += c.t
            visibleCount += 1
        end if
        i += 1
    end while
    if m.subLabel.text <> txt
        m.subLabel.text = txt
        m.subShadow.text = txt
    end if
end sub

sub OnVodOsdVisibilityChanged(event as Object)
    if m.osd = invalid or m.subGroup = invalid then return
    sender = event.GetRoSGNode()
    if sender = invalid or not sender.IsSameNode(m.osd) then return
    ' En FHD el borde inferior del SRT sube a 648, antes de la portada en y=676.
    if m.osd.visible
        m.subGroup.translation = [0, -320]
    else
        if m.vodSeekBubble <> invalid then ClearVodSeekIntent()
        m.subGroup.translation = [0, 0]
    end if
end sub

sub SetLocalSubtitleOffset(offset as Float)
    if not SaveSubtitleOffsetPreference(offset)
        FlashAV("No se pudo guardar el ajuste de subtítulos")
        return
    end if
    m.subOffset = offset
    RenderSubAt(SubtitlePosition())
    sign = "+"
    if offset < 0 then sign = ""
    FlashAV("Sync subtítulos locales: " + sign + Str(offset).Trim() + "s")
end sub

' El proveedor sólo declara idioma y URL; no existe ID estable de archivo.
function UniqueExternalSubtitleLanguageIndex(language as Dynamic) as Integer
    if WatchTrackLanguage(language) = invalid or Type(m.vodSubs) <> "roArray" then return -1
    candidate = -1
    for index = 0 to m.vodSubs.Count() - 1
        item = m.vodSubs[index]
        if Type(item) = "roAssociativeArray"
            if CaptionFieldText(item.url) <> "" and NativeCaptionLanguageIdentity(item.lang) = language
                if candidate >= 0 then return -1
                candidate = index
            end if
        end if
    end for
    if candidate < 0 then return -1
    url = m.vodSubs[candidate].url
    ' Una misma URL con declaraciones de idioma distintas es ambigua.
    matches = 0
    for each item in m.vodSubs
        if Type(item) = "roAssociativeArray" and CaptionFieldText(item.url) = url then matches += 1
    end for
    if matches <> 1 then return -1
    return candidate
end function

sub RememberExternalSubtitleResource(url as String, durable as Boolean)
    owner = CurrentVodTrackOwner()
    if owner = invalid or Type(m.vodSubs) <> "roArray" then return
    if m.subLangIdx < 0 or m.subLangIdx >= m.vodSubs.Count() then return
    item = m.vodSubs[m.subLangIdx]
    if Type(item) <> "roAssociativeArray" or CaptionFieldText(item.url) <> url then return
    owner.url = url
    owner.language = NativeCaptionLanguageIdentity(item.lang)
    owner.ready = false
    owner.durable = durable
    m.externalSubtitleRequest = owner
end sub

function OwnsExternalSubtitleResource(owner as Object) as Boolean
    if owner = invalid or m.osdMode <> "vod" or m.top = invalid then return false
    if owner.scope <> m.vodWatchAttemptScope or owner.scope <> CurrentWatchScope() then return false
    if owner.catalogContext = invalid or owner.catalogContext <> m.vodPlaybackCatalogContext or owner.catalogContext <> CurrentPortalCatalogContext() then return false
    if owner.generation <> m.vodGen or owner.contentId <> m.top.vodContentId or owner.seriesId <> m.top.vodSeriesContentId then return false
    if Type(m.vodSubs) <> "roArray" or m.subLangIdx < 0 then return false
    if m.subLangIdx >= m.vodSubs.Count() then return false
    item = m.vodSubs[m.subLangIdx]
    if Type(item) <> "roAssociativeArray" then return false
    return CaptionFieldText(item.url) = owner.url and NativeCaptionLanguageIdentity(item.lang) = owner.language
end function

sub RestoreDurableExternalSubtitlePreference(confirmed as Object)
    if SameWatchAttempt(m.externalSubtitleRestoreAttempt,confirmed) then return
    owner = CurrentVodTrackOwner()
    if not SameWatchAttempt(confirmed,owner) then return
    if m.vodPlaybackState <> "PLAYBACK_PLAYING" or m.video.state <> "playing" then return
    m.externalSubtitleRestoreAttempt = owner
    if m.subLangIdx <> -1 or m.srtTask <> invalid or m.captionOffRequested = true then return
    if m.video.globalCaptionMode <> "Off" then return
    manual = m.nativeCaptionManualOwner
    if manual <> invalid
        if manual.scope = owner.scope and manual.generation = owner.generation and manual.contentId = owner.contentId and manual.seriesId = owner.seriesId then return
    end if
    ' Sólo una consulta local por intento, sin reintentar una pista ausente.
    record = ReadOwnedVodTrackRecord(owner)
    if record = invalid or record.subtitleMode <> "external" then return
    candidate = UniqueExternalSubtitleLanguageIndex(record.subtitleLanguage)
    if candidate < 0 or not SameWatchAttempt(owner,CurrentVodTrackOwner()) or owner.catalogContext <> m.vodPlaybackCatalogContext then return
    m.subLangIdx = candidate
    LoadSub(m.vodSubs[candidate].url,true)
end sub
