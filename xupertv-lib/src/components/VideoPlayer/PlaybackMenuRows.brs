function ActiveLabelOf(items as Object, fallback as String) as String
    for each it in items
        if it.active = true or it.kind = "pending" or it.kind = "unavailable" then return SafeStr(it.label)
    end for
    return fallback
end function

function BuildPlayerMenuRows() as Object
    audioItems = GetAudioChoices()
    subItems = GetSubChoices()
    fmts = ScreenFormats()
    screenVal = fmts[m.screenModeIdx].name
    audioFallback = "Por defecto"
    if m.menuMode = "vod"
        for each item in audioItems
            if item.kind = "native" or item.kind = "tsidx"
                audioFallback = "Idioma no confirmado"
                exit for
            end if
        end for
    end if
    audioVal = ActiveLabelOf(audioItems, audioFallback)
    if audioItems.Count() > 1 then audioVal = audioVal + " (" + audioItems.Count().ToStr() + ")"
    subVal = ActiveLabelOf(subItems, "Sin selección confirmada")
    if subItems.Count() > 0 and subItems[0].active = true
        if m.menuMode = "vod" and subItems[0].offConfirmed = false
            subVal = "Sin selección confirmada"
            if subItems[0].offRequested = true then subVal = "Apagado solicitado"
        else if subItems.Count() > 1
            subVal = "Apagados (" + (subItems.Count() - 1).ToStr() + " disp.)"
        end if
    end if

    rows = []
    if m.menuMode = "live" or m.menuMode = "live-direct"
        favVal = Tern(m.top.isFavorite = true, "En Favoritos", "Agregar")
        if m.menuMode = "live" then rows.Push({ id: "guide",  label: "Lista de canales",     val: "Abrir guía",     hasSub: false })
        rows.Push({ id: "audio",  label: "Audio",       val: audioVal,         hasSub: true })
        rows.Push({ id: "subs",   label: "Subtítulos (CC)",      val: subVal,           hasSub: true })
        rows.Push({ id: "screen", label: "Formato de pantalla",  val: screenVal,        hasSub: true })
        rows.Push({ id: "fav",    label: "Favorito",             val: favVal,           hasSub: false })
        rows.Push({ id: "exit",   label: "Salir de TV en vivo",  val: Tern(m.menuMode = "live-direct", "Volver", "Inicio"), hasSub: false })
    else
        isPaused = (m.video <> invalid and m.video.state = "paused")
        playVal = Tern(isPaused, "Reanudar", "Pausar")
        cfgs = SubSizeConfigs()
        sign = "+"
        if m.subOffset < 0 then sign = ""
        subCfgVal = sign + Str(m.subOffset).Trim() + "s · " + cfgs[m.subSizeIdx].name
        qItems = GetQualityChoices()
        qVal = ActiveLabelOf(qItems, "Automática")
        if qItems.Count() > 1
            for each qi in qItems
                if qi.active = true and SafeStr(qi.shortLabel) <> ""
                    qVal = SafeStr(qi.shortLabel) + " (" + qItems.Count().ToStr() + " disp.)"
                    exit for
                end if
            end for
        end if
        rows.Push({ id: "playpause", label: "Reproducción",        val: playVal,   hasSub: false })
        rows.Push({ id: "quality",   label: "Calidad de video",    val: qVal,      hasSub: qItems.Count() > 1 })
        rows.Push({ id: "audio",     label: "Audio",      val: audioVal,  hasSub: true })
        rows.Push({ id: "subs",      label: "Subtítulos",          val: subVal,    hasSub: true })
        rows.Push({ id: "subcfg",    label: "Tamaño y sincronización",  val: subCfgVal, hasSub: true })
        rows.Push({ id: "screen",    label: "Formato de pantalla", val: screenVal, hasSub: true })
        rows.Push({ id: "exit",      label: "Salir de reproducción",     val: "Volver",  hasSub: false })
        episode = m.top.episodeNavigation
        if m.vodSourceInstalled = true and m.vodIgnoreTerminal <> true and m.video <> invalid and (m.video.state = "playing" or m.video.state = "paused") and Type(episode) = "roAssociativeArray" and episode.epoch <> invalid and episode.contentId = m.top.vodContentId and episode.seriesId = m.top.vodSeriesContentId
            if episode.listAvailable = true and CanRequestRetainedSeasonList(episode.contentId, episode.seriesId)
                rows.Push({id:"episodeList",label:"Episodios",val:"Temporada actual",hasSub:false,episode:{epoch:episode.epoch,contentId:episode.contentId,seriesId:episode.seriesId,direction:"list",generation:m.vodGen,attempt:m.audioMenuPlaybackSerial,rendererEpoch:m.video.playbackNoticeEpoch}})
            end if
            previousSeries = SafeStr(episode.previousSeriesId)
            if previousSeries = "" then previousSeries = episode.seriesId
            nextSeries = SafeStr(episode.nextSeriesId)
            if nextSeries = "" then nextSeries = episode.seriesId
            if SafeStr(episode.previousId) <> "" then rows.Push({id:"previousEpisode", label:"Episodio anterior", val:"Reproducir", hasSub:false, episode:{epoch:episode.epoch,contentId:episode.contentId,seriesId:episode.seriesId,targetId:episode.previousId,targetSeriesId:previousSeries,direction:"previous"}})
            if episode.previousPending = true and previousSeries <> episode.seriesId then rows.Push({id:"previousEpisode",label:"Temporada anterior",val:"Cargar episodios",hasSub:false,episode:{epoch:episode.epoch,contentId:episode.contentId,seriesId:episode.seriesId,targetId:"",targetSeriesId:previousSeries,pending:true,direction:"previous"}})
            if episode.nextPending = true and nextSeries <> episode.seriesId then rows.Push({id:"nextEpisode",label:"Temporada siguiente",val:"Cargar episodios",hasSub:false,episode:{epoch:episode.epoch,contentId:episode.contentId,seriesId:episode.seriesId,targetId:"",targetSeriesId:nextSeries,pending:true,direction:"next"}})
            if SafeStr(episode.nextId) <> "" then rows.Push({id:"nextEpisode", label:"Episodio siguiente", val:"Reproducir", hasSub:false, episode:{epoch:episode.epoch,contentId:episode.contentId,seriesId:episode.seriesId,targetId:episode.nextId,targetSeriesId:nextSeries,direction:"next"}})
        end if
    end if
    return rows
end function
