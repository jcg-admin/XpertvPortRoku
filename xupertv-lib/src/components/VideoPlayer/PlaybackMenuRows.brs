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
    audioVal = ActiveLabelOf(audioItems, "Por defecto")
    if audioItems.Count() > 1 then audioVal = audioVal + " (" + audioItems.Count().ToStr() + ")"
    subVal = ActiveLabelOf(subItems, "Apagados")
    if subItems.Count() > 1 and m.subLangIdx < 0 and SafeStr(m.nativeSubTrack) = ""
        subVal = "Apagados (" + (subItems.Count() - 1).ToStr() + " disp.)"
    end if

    rows = []
    if m.menuMode = "live"
        favVal = Tern(m.top.isFavorite = true, "★ En Favoritos", "☆ Agregar")
        rows.Push({ id: "guide",  label: "Lista de canales",     val: "Abrir guía",     hasSub: false })
        rows.Push({ id: "audio",  label: "Idioma / Audio",       val: audioVal,         hasSub: true })
        rows.Push({ id: "subs",   label: "Subtítulos (CC)",      val: subVal,           hasSub: true })
        rows.Push({ id: "screen", label: "Formato de pantalla",  val: screenVal,        hasSub: true })
        rows.Push({ id: "fav",    label: "Favorito",             val: favVal,           hasSub: false })
        rows.Push({ id: "exit",   label: "Salir de TV en vivo",  val: "Inicio",         hasSub: false })
    else
        isPaused = (m.video <> invalid and m.video.state = "paused")
        playVal = Tern(isPaused, "▶ Reanudar", "⏸ Pausar")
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
        rows.Push({ id: "quality",   label: "Calidad de video",    val: qVal,      hasSub: true })
        rows.Push({ id: "audio",     label: "Idioma / Audio",      val: audioVal,  hasSub: true })
        rows.Push({ id: "subs",      label: "Subtítulos",          val: subVal,    hasSub: true })
        rows.Push({ id: "subcfg",    label: "Sync y tamaño sub.",  val: subCfgVal, hasSub: true })
        rows.Push({ id: "screen",    label: "Formato de pantalla", val: screenVal, hasSub: true })
        rows.Push({ id: "exit",      label: "Salir del video",     val: "Volver",  hasSub: false })
    end if
    return rows
end function
