function GetAudioChoices() as Object
    items = []
    at = invalid
    if m.video <> invalid then at = m.video.availableAudioTracks
    curTrack = GetActiveAudioTrackId()
    if at <> invalid and at.Count() > 0
        varTokens = invalid
        matchedAny = false
        idx = 0
        for each t in at
            tid = SafeStr(t.Track)
            if tid = "" then tid = SafeStr(t.TrackName)
            if tid = "" then tid = SafeStr(t.Id)
            ' El ciclo rápido debe avanzar a una identidad distinta y seleccionable.
            duplicate = false
            for each choice in items
                if choice.trackId = tid then duplicate = true : exit for
            end for
            if tid <> "" and not duplicate
                lang = SafeStr(t.Language)
                if (lang = "" or LCase(lang) = "und") and m.vodVariants <> invalid and m.vodVariants.Count() > 0
                    if varTokens = invalid then varTokens = VodVariantAudioTokens()
                    if idx < varTokens.Count() then lang = varTokens[idx]
                end if
                tName = SafeStr(t.Name)
                lbl = ""
                if lang <> "" then lbl = LangName(lang)
                if tName <> "" and LCase(tName) <> LCase(lbl)
                    if lbl <> "" then lbl = lbl + " (" + tName + ")" else lbl = tName
                end if
                if lbl = "" then lbl = "Audio " + (idx + 1).ToStr()
                isAct = (tid <> "" and tid = curTrack)
                if isAct then matchedAny = true
                items.Push({ kind: "native", trackId: tid, label: lbl, active: isAct })
            end if
            idx = idx + 1
        end for
        if not matchedAny and items.Count() > 0 then items[0].active = true
    end if
    if items.Count() <= 1 and m.osdMode = "vod" and m.tsSelectable = true and m.playingBridge <> true
        tsList = m.tsAudioTracks
        if tsList = invalid
            vt = VodVariantAudioTokens()
            if vt.Count() > 1
                tsList = []
                for vi = 0 to vt.Count() - 1
                    tsList.Push({ idx: vi, lang: vt[vi] })
                end for
            end if
        end if
        if tsList <> invalid and tsList.Count() > 1
            curTsIdx = m.tsActiveAudioIdx
            tsItems = []
            for ti = 0 to tsList.Count() - 1
                tk = tsList[ti]
                tLang = SafeStr(tk.lang)
                tLbl = SingleLangName(tLang)
                if tLbl = "" or tLbl = "Idioma" then tLbl = "Audio " + (ti + 1).ToStr()
                tsItems.Push({
                    kind: "tsidx",
                    idx: ti,
                    label: tLbl + " (Pista " + (ti + 1).ToStr() + ")",
                    active: (ti = curTsIdx)
                })
            end for
            return tsItems
        end if
    end if
    if items.Count() <= 1 and m.osdMode = "vod" and m.vodVariants <> invalid and m.vodVariants.Count() > 1
        seenMc = {}
        curMc = ""
        if m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            curMc = SafeStr(m.vodVariants[m.vodVariantIdx].mediaCode)
        end if
        vodItems = []
        for i = 0 to m.vodVariants.Count() - 1
            v = m.vodVariants[i]
            mc = SafeStr(v.mediaCode)
            if mc <> "" and seenMc[mc] = invalid
                seenMc[mc] = true
                vodItems.Push({
                    kind: "variant",
                    varIdx: i,
                    mediaCode: mc,
                    label: VodVariantLabel(v),
                    active: (mc = curMc)
                })
            end if
        end for
        if vodItems.Count() > 1
            return vodItems
        end if
    end if
    if items.Count() = 0
        lblDef = "Por defecto"
        if SafeStr(m.video.audioFormat) <> "" then lblDef = "Por defecto (" + UCase(SafeStr(m.video.audioFormat)) + ")"
        items.Push({ kind: "none", trackId: "", label: lblDef, active: true })
    end if
    return items
end function

sub ApplyAudioChoice(it as Object)
    if it = invalid then return
    if it.kind = "native" and SafeStr(it.trackId) <> ""
        m.manualAudioSet = true
        m.video.audioTrack = SafeStr(it.trackId)
        FlashAV("Audio: " + SafeStr(it.label))
    else if it.kind = "tsidx" and it.idx <> invalid and m.tsSelectable = true
        m.manualAudioSet = true
        m.vodTargetAudioIdx = it.idx
        resumePos = CurPos()
        if resumePos > 3 then m.pendingVodSeek = resumePos
        m.preserveSubsOnPlay = true
        FlashAV("Audio: " + SafeStr(it.label))
        PlayVodUrlAt(m.vodUrlIdx)
    else if it.kind = "variant" and it.varIdx <> invalid
        m.manualAudioSet = true
        FlashAV("Cambiando audio: " + SafeStr(it.label))
        SwitchVodVariantByIndex(it.varIdx)
    else
        FlashAV("Audio único disponible")
    end if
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

sub OnAvailableAudioTracks(event as Object)
    ' Una notificación en cola puede llegar después de retirar el contenido.
    if m.video = invalid or m.video.content = invalid then return
    AutoSelectSpanishAudio()
    if m.menuOpen then RenderPlayerMenu()
end sub

sub AutoSelectSpanishAudio()
    if m.manualAudioSet = true or m.autoAudioPicked = true then return
    if m.video = invalid then return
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
        tid = SafeStr(t.Track)
        if tid = "" then tid = SafeStr(t.TrackName)
        if tid = "" then tid = SafeStr(t.Id)
        lang = SafeStr(t.Language)
        tName = SafeStr(t.Name)
        desc = SafeStr(t.Description)
        r1 = AudioTokenPenalty(lang)
        r2 = AudioTokenPenalty(tName)
        r3 = AudioTokenPenalty(desc)
        rank = r1
        if r2 < rank then rank = r2
        if r3 < rank then rank = r3
        if rank = 1000 and (lang = "" or LCase(lang) = "und") and m.vodVariants <> invalid and m.vodVariants.Count() > 0
            if varTokens = invalid then varTokens = VodVariantAudioTokens()
            if i < varTokens.Count() then rank = AudioTokenPenalty(varTokens[i])
        end if
        ' Solo auto-seleccionar si la pista es español/latino/castellano (<= 200)
        if tid <> "" and rank <= 200 and rank < bestRank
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

function GetActiveAudioTrackId() as String
    if m.video = invalid then return ""
    if m.video.HasField("audioTrack")
        atId = SafeStr(m.video.audioTrack)
        if atId <> "" then return atId
    end if
    if m.video.HasField("currentAudioTrack")
        cat = m.video.currentAudioTrack
        if type(cat) = "roString" or type(cat) = "String"
            if cat <> "" then return cat
        else if type(cat) = "roAssociativeArray"
            tid = SafeStr(cat.Track)
            if tid = "" then tid = SafeStr(cat.TrackName)
            if tid = "" then tid = SafeStr(cat.Id)
            if tid <> "" then return tid
        end if
    end if
    return ""
end function

function VodVariantAudioTokens() as Object
    out = []
    if m.osdMode <> "vod" or m.vodVariants = invalid then return out
    if m.vodVariantIdx = invalid or m.vodVariantIdx < 0 or m.vodVariantIdx >= m.vodVariants.Count() then return out
    a = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo).Trim()
    if a = "" then return out
    norm = a.Replace("/", ",").Replace("|", ",").Replace(";", ",")
    for each tk in norm.Split(",")
        trimmed = tk.Trim()
        if trimmed <> "" then out.Push(trimmed)
    end for
    return out
end function

function AudioTokenPenalty(tok as String) as Integer
    t = LCase(tok).Trim()
    if t = "" then return 1000
    if Instr(1, t, "latino") > 0 or Instr(1, t, "latam") > 0 or Instr(1, t, "419") > 0 or Instr(1, t, "latin america") > 0 or t = "es-mx" or t = "es-la" then return 0
    if Instr(1, t, "castellano") > 0 or Instr(1, t, "espana") > 0 or Instr(1, t, "españa") > 0 or Instr(1, t, "es-es") > 0 then return 200
    if t = "es" or t = "spa" or t = "esp" or t = "esl" or Left(t, 3) = "es-" or Left(t, 3) = "spa" or Instr(1, t, "espa") > 0 or Instr(1, t, "spanish") > 0 or Instr(1, t, "espanol") > 0 then return 50
    if t = "en" or t = "eng" or Left(t, 3) = "en-" or Instr(1, t, "english") > 0 or Instr(1, t, "ingles") > 0 or Instr(1, t, "inglés") > 0 then return 800
    if t = "pt" or t = "por" or Left(t, 3) = "pt-" or Instr(1, t, "portug") > 0 or Instr(1, t, "brasil") > 0 or Instr(1, t, "brazil") > 0 then return 3000
    return 1000
end function

function CurPos() as Integer
    p = m.video.position
    if p = invalid then return 0
    return p
end function

function LangName(code as String) as String
    s = SafeStr(code).Trim()
    if s = "" then return "Idioma"
    if Instr(1, s, ",") = 0 then return SingleLangName(s)
    parts = s.Split(",")
    out = ""
    seen = {}
    for each p in parts
        lbl = SingleLangName(p)
        if lbl <> "" and seen[lbl] = invalid
            seen[lbl] = true
            if out <> "" then out = out + " · "
            out = out + lbl
        end if
    end for
    if out = "" then return UCase(s)
    return out
end function

function SingleLangName(code as String) as String
    c = LCase(code).Trim()
    if Instr(1, c, "latino") > 0 or Instr(1, c, "latam") > 0 or c = "419" then return "Español Latino"
    if Instr(1, c, "castellano") > 0 then return "Español (Cast.)"
    if c = "es" or c = "spa" or c = "esp" or Instr(1, c, "espa") > 0 or Instr(1, c, "spanish") > 0 then return "Español"
    if c = "en" or c = "eng" or Instr(1, c, "english") > 0 then return "English"
    if c = "pt" or c = "por" or Instr(1, c, "portug") > 0 or Instr(1, c, "brasil") > 0 then return "Português"
    if c = "fr" or c = "fra" or c = "fre" then return "Français"
    if c = "ja" or c = "jpn" then return "Japonés"
    if c = "" then return "Idioma"
    return UCase(c)
end function

function VodVariantLabel(v as Object) as String
    parts = []
    aud = SafeStr(v.audioInfo).Trim()
    if aud <> "" then parts.Push(LangName(aud))
    qualityText = SafeStr(v.quality).Trim()
    if qualityText <> ""
        parts.Push(qualityText)
    else if v.height <> invalid and v.height > 0
        parts.Push(v.height.ToStr() + "p")
    end if
    c = SafeStr(v.codec).Trim()
    if c <> "" then parts.Push(c)
    if parts.Count() = 0 then return "Pista principal"
    out = ""
    for each p in parts
        if out <> "" then out = out + " · "
        out = out + p
    end for
    return out
end function

sub RenderPlayerMenu()
    if m.playerMenu = invalid then return
    m.playerMenu.RemoveChildren(m.playerMenu.GetChildren(-1, 0))
    if not m.menuOpen
        m.playerMenu.visible = false
        return
    end if
    m.playerMenu.visible = true
    m.menuRows = BuildPlayerMenuRows()

    scrim = m.playerMenu.CreateChild("Rectangle")
    scrim.width = 1920 : scrim.height = 1080 : scrim.color = "0x05060C99"

    hasSub = (m.menuSubMode <> "")
    if m.menuSubMode <> "audio"
        m.menuAudioKey = ""
        m.menuAudioDirty = false
    end if
    MAIN_W = 810
    SUB_W  = 590
    GAP_X  = 24
    TOTAL_W = Tern(hasSub, MAIN_W + GAP_X + SUB_W, MAIN_W)
    PANEL_X = Int((1920 - TOTAL_W) / 2)
    ROW_H = 66
    ROW_STEP = 74
    PANEL_H = 176 + m.menuRows.Count() * ROW_STEP
    if PANEL_H < 480 then PANEL_H = 480
    PANEL_Y = Int((1080 - PANEL_H) / 2)

    panelBorder = m.playerMenu.CreateChild("Poster")
    panelBorder.uri = "pkg:/images/ui/card_white.9.png"
    panelBorder.translation = [PANEL_X - 2, PANEL_Y - 2]
    panelBorder.width = MAIN_W + 4 : panelBorder.height = PANEL_H + 4
    panelBorder.blendColor = "0xFFFFFF38"

    panel = m.playerMenu.CreateChild("Poster")
    panel.uri = "pkg:/images/ui/card_white.9.png"
    panel.translation = [PANEL_X, PANEL_Y]
    panel.width = MAIN_W : panel.height = PANEL_H
    panel.blendColor = "0x121624EE"

    accent = m.playerMenu.CreateChild("Rectangle")
    accent.translation = [PANEL_X + 18, PANEL_Y + 28] : accent.width = 5 : accent.height = 68 : accent.color = THEME_ACCENT()

    hdrTitle = m.playerMenu.CreateChild("Label")
    hdrTitle.translation = [PANEL_X + 36, PANEL_Y + 26]
    hdrTitle.width = MAIN_W - 72 : hdrTitle.height = 38
    hdrTitle.text = "MENÚ DE REPRODUCCIÓN"
    hdrTitle.font = FormatMenuText("", 26, true)
    hdrTitle.color = THEME_ACCENT_LT()

    hdrSub = m.playerMenu.CreateChild("Label")
    hdrSub.translation = [PANEL_X + 36, PANEL_Y + 66]
    hdrSub.width = MAIN_W - 72 : hdrSub.height = 32
    hdrSub.text = SafeStr(m.top.channelName)
    hdrSub.font = FormatMenuText("", 21, false)
    hdrSub.color = THEME_MUTED()
    hdrSub.ellipsisText = "..."

    for i = 0 to m.menuRows.Count() - 1
        r = m.menuRows[i]
        ry = PANEL_Y + 114 + i * ROW_STEP
        foc = (i = m.menuCursor)
        if foc and not hasSub
            rRing = m.playerMenu.CreateChild("Poster")
            rRing.uri = "pkg:/images/ui/pill_white.9.png"
            rRing.translation = [PANEL_X + 24, ry - 2]
            rRing.width = MAIN_W - 48 : rRing.height = ROW_H + 4
            rRing.blendColor = "0xFFFFFF66"
        end if
        rbg = m.playerMenu.CreateChild("Poster")
        rbg.uri = "pkg:/images/ui/pill_white.9.png"
        rbg.translation = [PANEL_X + 26, ry]
        rbg.width = MAIN_W - 52 : rbg.height = ROW_H
        rbg.blendColor = Tern(foc, Tern(hasSub, "0x2E1065EA", THEME_ACCENT()), "0x1A2033D8")

        if foc
            rbar = m.playerMenu.CreateChild("Rectangle")
            rbar.translation = [PANEL_X + 34, ry + 14] : rbar.width = 4 : rbar.height = ROW_H - 28 : rbar.color = "0xFFFFFFFF"
        end if

        rlbl = m.playerMenu.CreateChild("Label")
        rlbl.translation = [PANEL_X + 48, ry]
        rlbl.width = 320 : rlbl.height = ROW_H : rlbl.vertAlign = "center"
        rlbl.text = r.label
        rlbl.font = FormatMenuText("", 22, true)
        rlbl.color = "0xFFFFFFFF"

        valTxt = SafeStr(r.val)
        if r.hasSub = true then valTxt = valTxt + "  ▸"
        rval = m.playerMenu.CreateChild("Label")
        rval.translation = [PANEL_X + 372, ry]
        rval.width = MAIN_W - 418 : rval.height = ROW_H
        rval.vertAlign = "center" : rval.horizAlign = "right" : rval.ellipsisText = "..."
        rval.text = valTxt
        rval.font = FormatMenuText("", 20, foc)
        rval.color = Tern(foc, "0xFFFFFFFF", THEME_ACCENT_LT())
    end for

    hint = m.playerMenu.CreateChild("Label")
    hint.translation = [PANEL_X + 34, PANEL_Y + PANEL_H - 44]
    hint.width = MAIN_W - 68 : hint.height = 28
    hint.text = Tern(hasSub, "▲▼ Elegir opción   ·   OK Aplicar   ·   ◀ / Atrás Volver", "▲▼ Elegir   ·   ◀▶ Cambiar rápido   ·   OK Lista   ·   Atrás Cerrar")
    hint.font = FormatMenuText("", 18, false)
    hint.color = THEME_MUTED()

    if hasSub
        m.menuSubItems = GetSubListForMode(m.menuSubMode)
        if m.menuSubMode = "audio"
            currentKey = AudioMenuKey(m.menuSubItems)
            if m.menuAudioKey <> "" and m.menuAudioKey <> currentKey then m.menuAudioDirty = true
            m.menuAudioKey = currentKey
        end if
        SUB_X = PANEL_X + MAIN_W + GAP_X
        VISIBLE_SUB = 7
        if m.menuSubCursor >= m.menuSubItems.Count() then m.menuSubCursor = m.menuSubItems.Count() - 1
        if m.menuSubCursor < 0 then m.menuSubCursor = 0
        startS = m.menuSubCursor - Int(VISIBLE_SUB / 2)
        if startS < 0 then startS = 0
        maxS = m.menuSubItems.Count() - VISIBLE_SUB
        if maxS < 0 then maxS = 0
        if startS > maxS then startS = maxS
        lastS = startS + VISIBLE_SUB - 1
        if lastS >= m.menuSubItems.Count() then lastS = m.menuSubItems.Count() - 1

        spanH = 148 + (lastS - startS + 1) * ROW_STEP
        if spanH < PANEL_H then spanH = PANEL_H

        sBorder = m.playerMenu.CreateChild("Poster")
        sBorder.uri = "pkg:/images/ui/card_white.9.png"
        sBorder.translation = [SUB_X - 2, PANEL_Y - 2]
        sBorder.width = SUB_W + 4 : sBorder.height = spanH + 4
        sBorder.blendColor = "0xFFFFFF38"

        spanel = m.playerMenu.CreateChild("Poster")
        spanel.uri = "pkg:/images/ui/card_white.9.png"
        spanel.translation = [SUB_X, PANEL_Y]
        spanel.width = SUB_W : spanel.height = spanH
        spanel.blendColor = "0x121624F2"

        sacc = m.playerMenu.CreateChild("Rectangle")
        sacc.translation = [SUB_X + 16, PANEL_Y + 34] : sacc.width = 4 : sacc.height = 40 : sacc.color = THEME_ACCENT_LT()

        subTitleMap = {
            audio: "IDIOMA / AUDIO",
            subs: "SUBTÍTULOS",
            subcfg: "SYNC Y TAMAÑO SUBTÍTULOS",
            screen: "FORMATO DE PANTALLA",
            quality: "CALIDAD DE VIDEO"
        }
        sTitle = m.playerMenu.CreateChild("Label")
        sTitle.translation = [SUB_X + 32, PANEL_Y + 34]
        sTitle.width = SUB_W - 64 : sTitle.height = 40
        sTitle.text = SafeStr(subTitleMap[m.menuSubMode])
        sTitle.font = FormatMenuText("", 24, true)
        sTitle.color = THEME_ACCENT_LT()

        for j = startS to lastS
            si = m.menuSubItems[j]
            sy = PANEL_Y + 114 + (j - startS) * ROW_STEP
            sfoc = (j = m.menuSubCursor)
            sact = (si.active = true)
            if sfoc
                srRing = m.playerMenu.CreateChild("Poster")
                srRing.uri = "pkg:/images/ui/pill_white.9.png"
                srRing.translation = [SUB_X + 22, sy - 2]
                srRing.width = SUB_W - 44 : srRing.height = ROW_H + 4
                srRing.blendColor = "0xFFFFFF66"
            end if
            sbg = m.playerMenu.CreateChild("Poster")
            sbg.uri = "pkg:/images/ui/pill_white.9.png"
            sbg.translation = [SUB_X + 24, sy]
            sbg.width = SUB_W - 48 : sbg.height = ROW_H
            sbg.blendColor = Tern(sfoc, THEME_ACCENT(), Tern(sact, "0x2E1065E8", "0x1A2033D8"))

            prefix = Tern(sact, "✓  ", "    ")
            slbl = m.playerMenu.CreateChild("Label")
            slbl.translation = [SUB_X + 40, sy]
            slbl.width = SUB_W - 80 : slbl.height = ROW_H
            slbl.vertAlign = "center" : slbl.ellipsisText = "..."
            slbl.text = prefix + SafeStr(si.label)
            slbl.font = FormatMenuText("", 21, sfoc or sact)
            slbl.color = Tern(sfoc, "0xFFFFFFFF", Tern(sact, THEME_ACCENT_LT(), "0xE2E8F0FF"))
        end for
    end if
end sub

function HandleMenuKey(key as String) as Boolean
    if not m.menuOpen then return false
    m.menuRows = BuildPlayerMenuRows()
    if m.menuRows.Count() = 0 then return true
    if m.menuCursor >= m.menuRows.Count() then m.menuCursor = m.menuRows.Count() - 1
    if m.menuCursor < 0 then m.menuCursor = 0

    if m.menuSubMode <> ""
        m.menuSubItems = GetSubListForMode(m.menuSubMode)
        if m.menuSubMode = "audio" and key = "OK"
            currentKey = AudioMenuKey(m.menuSubItems)
            if m.menuAudioDirty or m.menuAudioKey <> currentKey
                RenderPlayerMenu()
                m.menuAudioDirty = false
                return true
            end if
            if m.video = invalid or m.video.content = invalid then return true
        end if
        if m.menuSubItems.Count() = 0
            m.menuSubMode = ""
            RenderPlayerMenu()
            return true
        end if
        if m.menuSubCursor >= m.menuSubItems.Count() then m.menuSubCursor = m.menuSubItems.Count() - 1
        if m.menuSubCursor < 0 then m.menuSubCursor = 0

        if key = "back" or key = "left"
            m.menuSubMode = ""
            RenderPlayerMenu()
            return true
        else if key = "up"
            m.menuSubCursor = (m.menuSubCursor - 1 + m.menuSubItems.Count()) mod m.menuSubItems.Count()
            RenderPlayerMenu()
            m.menuAudioDirty = false
            return true
        else if key = "down"
            m.menuSubCursor = (m.menuSubCursor + 1) mod m.menuSubItems.Count()
            RenderPlayerMenu()
            m.menuAudioDirty = false
            return true
        else if key = "OK"
            chosen = m.menuSubItems[m.menuSubCursor]
            subMode = m.menuSubMode
            ApplySubItemChoice(subMode, chosen)
            if subMode <> "subcfg"
                m.menuSubMode = ""
            end if
            RenderPlayerMenu()
            return true
        end if
        return true
    end if

    curRow = m.menuRows[m.menuCursor]
    if key = "back" or key = "options"
        ClosePlayerMenu()
        return true
    else if key = "up"
        m.menuCursor = (m.menuCursor - 1 + m.menuRows.Count()) mod m.menuRows.Count()
        RenderPlayerMenu()
        return true
    else if key = "down"
        m.menuCursor = (m.menuCursor + 1) mod m.menuRows.Count()
        RenderPlayerMenu()
        return true
    else if key = "left"
        QuickCycleRow(curRow.id, -1)
        RenderPlayerMenu()
        return true
    else if key = "right"
        QuickCycleRow(curRow.id, 1)
        RenderPlayerMenu()
        return true
    else if key = "play"
        if m.osdMode = "vod"
            if m.video.state = "paused"
                m.video.control = "resume"
            else
                m.video.control = "pause"
            end if
            RenderPlayerMenu()
        end if
        return true
    else if key = "OK"
        if curRow.id = "playpause"
            if m.video.state = "paused"
                m.video.control = "resume"
            else
                m.video.control = "pause"
            end if
            RenderPlayerMenu()
        else if curRow.id = "guide"
            ClosePlayerMenu()
            m.top.menuAction = "openGuide"
        else if curRow.id = "fav"
            m.top.menuAction = "toggleFav"
        else if curRow.id = "exit"
            ClosePlayerMenu()
            m.top.menuAction = "exitPlayer"
        else if curRow.hasSub = true
            m.menuSubMode = curRow.id
            m.menuSubItems = GetSubListForMode(m.menuSubMode)
            m.menuSubCursor = 0
            for i = 0 to m.menuSubItems.Count() - 1
                if m.menuSubItems[i].active = true then m.menuSubCursor = i : exit for
            end for
            RenderPlayerMenu()
        end if
        return true
    end if
    return true
end function

sub ApplySubItemChoice(subMode as String, it as Object)
    if it = invalid then return
    if subMode = "audio"
        ApplyAudioChoice(it)
    else if subMode = "subs"
        ApplySubChoice(it)
    else if subMode = "quality"
        if it.kind = "variant" and it.varIdx <> invalid
            FlashAV("Calidad: " + SafeStr(it.shortLabel))
            SwitchVodVariantByIndex(it.varIdx)
        else
            FlashAV(SafeStr(it.label))
        end if
    else if subMode = "screen"
        m.screenModeIdx = it.idx
        SavePlayerPrefInt("screen_mode", m.screenModeIdx)
        ApplyScreenFormat()
        FlashAV("Pantalla: " + SafeStr(it.label))
    else if subMode = "subcfg"
        if it.kind = "sync"
            NudgeSub(it.delta)
        else if it.kind = "syncReset"
            m.subOffset = 0.0
            RenderSubAt(CurPos())
            FlashAV("Sub sync: 0.0s")
        else if it.kind = "subsize"
            m.subSizeIdx = it.idx
            SavePlayerPrefInt("sub_size", m.subSizeIdx)
            ApplySubSize()
            cfgs = SubSizeConfigs()
            FlashAV("Tamaño subtítulos: " + cfgs[m.subSizeIdx].name)
        end if
    end if
end sub

function GetSubListForMode(subMode as String) as Object
    if subMode = "audio" then return GetAudioChoices()
    if subMode = "subs" then return GetSubChoices()
    if subMode = "quality" then return GetQualityChoices()
    if subMode = "subcfg" then return GetSubCfgChoices()
    if subMode = "screen"
        fmts = ScreenFormats()
        out = []
        for i = 0 to fmts.Count() - 1
            out.Push({ kind: "screen", idx: i, label: fmts[i].name, active: (i = m.screenModeIdx) })
        end for
        return out
    end if
    return []
end function

sub QuickCycleRow(rowId as String, stepDir as Integer)
    if rowId = "screen"
        fmts = ScreenFormats()
        m.screenModeIdx = (m.screenModeIdx + stepDir + fmts.Count()) mod fmts.Count()
        SavePlayerPrefInt("screen_mode", m.screenModeIdx)
        ApplyScreenFormat()
        FlashAV("Pantalla: " + fmts[m.screenModeIdx].name)
    else if rowId = "subcfg"
        NudgeSub(stepDir * 0.5)
    else if rowId = "audio" or rowId = "subs" or rowId = "quality"
        items = GetSubListForMode(rowId)
        if items.Count() <= 1
            if rowId = "quality" then FlashAV("Solo " + ActiveLabelOf(items, "esta calidad") + " en este título")
            return
        end if
        curIdx = 0
        for i = 0 to items.Count() - 1
            if items[i].active = true then curIdx = i : exit for
        end for
        nxtIdx = (curIdx + stepDir + items.Count()) mod items.Count()
        ApplySubItemChoice(rowId, items[nxtIdx])
    end if
end sub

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

function ActiveLabelOf(items as Object, fallback as String) as String
    for each it in items
        if it.active = true then return SafeStr(it.label)
    end for
    return fallback
end function

function GetSubChoices() as Object
    items = []
    offActive = (m.subLangIdx < 0 and SafeStr(m.nativeSubTrack) = "")
    items.Push({ kind: "off", label: "Apagados (Off)", active: offActive })
    if m.vodSubs <> invalid and m.vodSubs.Count() > 0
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
        for each t in st
            tid = SafeStr(t.TrackName)
            if tid = "" then tid = SafeStr(t.Track)
            if tid <> ""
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

function GetQualityChoices() as Object
    items = []
    if m.osdMode = "vod" and m.vodVariants <> invalid and m.vodVariants.Count() > 0
        seenMc = {}
        audSeen = {}
        curMc = ""
        if m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            curMc = SafeStr(m.vodVariants[m.vodVariantIdx].mediaCode)
        end if
        for each vAud in m.vodVariants
            aKey = SafeStr(vAud.audioInfo).Trim()
            if aKey <> "" then audSeen[aKey] = true
        end for
        includeAudio = (audSeen.Count() > 1)
        for i = 0 to m.vodVariants.Count() - 1
            v = m.vodVariants[i]
            mc = SafeStr(v.mediaCode)
            if mc <> "" and seenMc[mc] = invalid
                seenMc[mc] = true
                h = 0
                if v.height <> invalid then h = Int(v.height)
                sc = 0
                if v.score <> invalid then sc = Int(v.score)
                items.Push({
                    kind: "variant",
                    varIdx: i,
                    height: h,
                    score: sc,
                    shortLabel: VodQualityShort(v),
                    label: VodQualityOptionLabel(v, includeAudio),
                    active: (mc = curMc)
                })
            end if
        end for
        n = items.Count()
        if n > 1
            for a = 0 to n - 2
                for b = a + 1 to n - 1
                    swap = false
                    if items[b].height > items[a].height
                        swap = true
                    else if items[b].height = items[a].height and items[b].score < items[a].score
                        swap = true
                    end if
                    if swap
                        tmp = items[a]
                        items[a] = items[b]
                        items[b] = tmp
                    end if
                end for
            end for
        end if
    end if
    if items.Count() = 0
        fmtInfo = SafeStr(m.video.videoFormat)
        audInfo = SafeStr(m.video.audioFormat)
        lbl = "Automática"
        if fmtInfo <> "" then lbl = Hardware_CodecLabel(fmtInfo)
        if lbl = "" then lbl = fmtInfo
        if audInfo <> "" then lbl = lbl + " · " + UCase(audInfo)
        items.Push({ kind: "none", height: 0, shortLabel: lbl, label: lbl + " (Única disponible)", active: true })
    else if items.Count() = 1
        items[0].label = SafeStr(items[0].label) + " (Única disponible)"
    end if
    return items
end function

function VodQualityShort(v as Object) as String
    if v = invalid then return "Automática"
    h = 0
    if v.height <> invalid then h = Int(v.height)
    if h >= 2000 then return "2160p (4K)"
    if h >= 1400 then return "1440p (QHD)"
    if h >= 1000 then return "1080p (Full HD)"
    if h >= 700 then return "720p (HD)"
    if h >= 450 then return "480p (SD)"
    if h > 0 then return h.ToStr() + "p"
    qualityText = SafeStr(v.quality).Trim()
    if qualityText <> "" then return qualityText
    return "Automática"
end function

function VodQualityOptionLabel(v as Object, includeAudio = false as Boolean) as String
    parts = [VodQualityShort(v)]
    c = SafeStr(v.codec).Trim()
    if c <> "" then parts.Push(c)
    if includeAudio
        aud = SafeStr(v.audioInfo).Trim()
        if aud <> "" then parts.Push(LangName(aud))
    end if
    out = ""
    for each p in parts
        if out <> "" then out = out + " · "
        out = out + p
    end for
    return out
end function

function VodTrackHeight(mv as Object, tm as Object, qText as String) as Integer
    h = Int(VodTrackNumber(mv, ["videoHeight", "height", "pixelHeight"]))
    if h > 0 then return h
    h = Int(VodTrackNumber(tm, ["videoHeight", "height", "pixelHeight"]))
    if h > 0 then return h
    qualityText = LCase(qText)
    if Instr(1, qualityText, "2160") > 0 or Instr(1, qualityText, "4k") > 0 or Instr(1, qualityText, "uhd") > 0 then return 2160
    if Instr(1, qualityText, "1440") > 0 then return 1440
    if Instr(1, qualityText, "1080") > 0 or Instr(1, qualityText, "fhd") > 0 then return 1080
    if Instr(1, qualityText, "720") > 0 or Instr(1, qualityText, "hd") > 0 then return 720
    if Instr(1, qualityText, "480") > 0 or Instr(1, qualityText, "sd") > 0 then return 480
    if Instr(1, qualityText, "360") > 0 then return 360
    return 0
end function

function VodTrackNumber(src as Object, keys as Object) as Float
    if src = invalid then return 0.0
    for each k in keys
        s = SafeStr(src[k]).Trim()
        if s <> ""
            n = Val(s)
            if n > 0 then return n
        end if
    end for
    return 0.0
end function

function GetSubCfgChoices() as Object
    cfgs = SubSizeConfigs()
    sign = "+"
    if m.subOffset < 0 then sign = ""
    curSync = sign + Str(m.subOffset).Trim() + "s"
    items = [
        { kind: "sync", delta: -1.0, label: "Sync -1.0s  (Actual: " + curSync + ")", active: false },
        { kind: "sync", delta: -0.5, label: "Sync -0.5s  (Actual: " + curSync + ")", active: false },
        { kind: "sync", delta:  0.5, label: "Sync +0.5s  (Actual: " + curSync + ")", active: false },
        { kind: "sync", delta:  1.0, label: "Sync +1.0s  (Actual: " + curSync + ")", active: false },
        { kind: "syncReset", label: "Reiniciar sync (0.0s)", active: (Abs(m.subOffset) < 0.05) }
    ]
    for i = 0 to cfgs.Count() - 1
        items.Push({
            kind: "subsize",
            idx: i,
            label: "Tamaño: " + cfgs[i].name + " (" + cfgs[i].px.ToStr() + "pt)",
            active: (i = m.subSizeIdx)
        })
    end for
    return items
end function

function ScreenFormats() as Object
    return [
        { name: "Original (Auto)", x: 0,    y: 0,    w: 1920, h: 1080 },
        { name: "Zoom Cine (115%)", x: -144, y: -81,  w: 2208, h: 1242 },
        { name: "Llenar Pantalla (134%)", x: -326, y: -184, w: 2572, h: 1448 },
        { name: "Zoom Máximo (150%)", x: -480, y: -270, w: 2880, h: 1620 },
        { name: "Compacto (92%)", x: 77,   y: 43,   w: 1766, h: 994 }
    ]
end function

function SubSizeConfigs() as Object
    return [
        { name: "Normal",     px: 38 },
        { name: "Grande",     px: 46 },
        { name: "Muy grande", px: 54 }
    ]
end function

function ClosePlayerMenu(dummy = "" as Dynamic) as Boolean
    if m.playerMenu <> invalid
        m.playerMenu.visible = false
        m.playerMenu.RemoveChildren(m.playerMenu.GetChildren(-1, 0))
    end if
    m.menuOpen = false
    m.menuSubMode = ""
    m.menuAudioKey = ""
    m.menuAudioDirty = false
    m.top.menuOpen = false
    return true
end function

function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
end function

function Tern(cond as Boolean, a as Dynamic, b as Dynamic) as Dynamic
    if cond then return a
    return b
end function

function AudioMenuKey(items as Object) as String
    key = AudioKeyPart(m.osdMode) + AudioKeyPart(m.vodGen) + AudioKeyPart(m.liveGen)
    key = key + AudioKeyPart(m.audioMenuPlaybackSerial)
    key = key + AudioKeyPart(m.vodVariantIdx) + AudioKeyPart(m.vodUrlIdx)
    for each item in items
        key = key + AudioKeyPart(item.kind) + AudioKeyPart(item.trackId)
        key = key + AudioKeyPart(item.idx) + AudioKeyPart(item.varIdx)
        key = key + AudioKeyPart(item.mediaCode) + AudioKeyPart(item.label)
    end for
    key = key + "|"
    if m.tsAudioTracks <> invalid
        for each track in m.tsAudioTracks
            key = key + AudioKeyPart(track.idx) + AudioKeyPart(track.pid) + AudioKeyPart(track.lang)
        end for
    end if
    return key
end function

function AudioKeyPart(value as Dynamic) as String
    raw = SafeStr(value)
    return Len(raw).ToStr() + ":" + raw
end function

function ForwardJson() as String
    return "[{""idx"":0,""pid"":257,""lang"":""spa""},{""idx"":1,""pid"":263,""lang"":""spa""}]"
end function

function ReverseJson() as String
    return "[{""idx"":0,""pid"":263,""lang"":""spa""},{""idx"":1,""pid"":257,""lang"":""spa""}]"
end function

function RemainingJson() as String
    return "[{""idx"":0,""pid"":263,""lang"":""spa""}]"
end function
' Dobles de límites: no simulan selección nativa ni transporte.
function SameNode(other)
    return m.nodeId = other.nodeId
end function
function EventNode()
    return m.node
end function
function EventData()
    return m.payload
end function
function HasField(name)
    return m.DoesExist(name)
end function
function NewNode(id, generation, selected)
    return {nodeId: id, generation: generation, selectedAudioIdx: selected, IsSameNode: SameNode}
end function
function NewEvent(node, payload)
    return {node: node, payload: payload, GetRoSGNode: EventNode, GetData: EventData}
end function
sub FlashAV(message as String)
    m.flash = message
end sub
sub PlayVodUrlAt(idx as Integer)
    m.launches = m.launches + 1
end sub
sub SwitchVodVariantByIndex(idx as Integer)
    m.switches = m.switches + 1
end sub
sub InitializeCase()
    m.video = {nodeId: "video", HasField: HasField, IsSameNode: SameNode, content: {url: "synthetic"}, availableAudioTracks: [], audioTrack: "", audioFormat: "aac", position: 10}
    m.osdMode = "vod"
    m.vodVariants = invalid
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.vodGen = 8
    m.tsSelectable = false
    m.playingBridge = false
    m.tsProxyTask = NewNode("current", 8, 0)
    m.tsActiveAudioIdx = 0
    m.tsAudioTracks = invalid
    m.vodTargetAudioIdx = -1
    m.manualAudioSet = false
    m.autoAudioPicked = false
    m.menuOpen = true
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.launches = 0
    m.switches = 0
    m.renders = 0
    m.flash = ""
end sub
function NativeForward()
    ' IDs sintéticos del Video, sin asociación inferida con PID TS.
    return [{Track: "native-a", Language: "spa"}, {Track: "native-b", Language: "spa"}]
end function
function NativeReverse()
    return [{Track: "native-b", Language: "spa"}, {Track: "native-a", Language: "spa"}]
end function

function NewVisual(kind)
    return {}
end function
function NoChildren(count, start)
    return []
end function
sub DropChildren(children)
end sub
function FormatMenuText(s, px, bold)
    return {}
end function
function THEME_ACCENT()
    return "0xFFFFFFFF"
end function
function THEME_ACCENT_LT()
    return "0xFFFFFFFF"
end function
function THEME_MUTED()
    return "0xFFFFFFFF"
end function
sub InitMenu()
    InitializeCase()
    m.top = {channelName: "Synthetic", isFavorite: false}
    m.playerMenu = {CreateChild: NewVisual, GetChildren: NoChildren, RemoveChildren: DropChildren}
    m.menuMode = "vod"
    m.menuCursor = 2
    m.menuSubMode = "audio"
    m.menuSubCursor = 0
    m.menuSubItems = []
    m.screenModeIdx = 0
    m.subSizeIdx = 1
    m.subOffset = 0
    m.subLangIdx = -1
    m.nativeSubTrack = ""
    m.vodSubs = []
    m.liveGen = 3
    m.audioMenuPlaybackSerial = 1
    m.menuAudioKey = ""
    m.menuAudioDirty = false
    m.video.availableAudioTracks = NativeForward()
    m.video.audioTrack = "native-b"
end sub
sub ShowMenuCase(name)
    print "@" + FormatJson({id: name, chosen: m.video.audioTrack, target: m.vodTargetAudioIdx, launches: m.launches, manual: m.manualAudioSet, submode: m.menuSubMode, cursor: m.menuSubCursor, count: m.menuSubItems.Count(), active: m.tsActiveAudioIdx})
end sub
sub ObserveTask(field, handler)
end sub
sub UnobserveTask(field)
end sub
function MockProxyTask()
    m.taskSeq = m.taskSeq + 1
    t = NewNode("task-" + Str(m.taskSeq), m.vodGen, 0)
    t.ObserveField = ObserveTask
    t.UnobserveField = UnobserveTask
    return t
end function
sub PlayUrl(url, headers, live, fmt)
    m.plays.Push(url)
end sub
sub StopVodDurTask()
    m.vodDurTask = invalid
end sub
sub StartVodDurTask(url, headers)
    m.durationStarts = m.durationStarts + 1
end sub
sub UpdateVodOsdMeta()
end sub
sub UpdateVodProgress(pos)
end sub
sub SetupTask()
    InitMenu()
    m.taskSeq = 0
    m.plays = []
    m.durationStarts = 0
    m.tsProxyTask.ObserveField = ObserveTask
    m.tsProxyTask.UnobserveField = UnobserveTask
    m.tsProxyTask.proxyUrl = "http://current.invalid"
    m.tsProxyTask.detectedTracksJson = ForwardJson()
    m.vodDirectUrl = "http://direct.invalid"
    m.vodDirectHeaders = {}
    m.vodDuration = 70
    m.vodDurTask = NewNode("duration",8,0)
    m.vodTargetAudioIdx = 1
    m.tsSelectable = true
    m.video.availableAudioTracks = []
    m.vodVariants = [{audioInfo:"spa|spa",mediaCode:"test"}]
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ForwardJson()))
end sub
sub TraceTask(id)
    owner = "none"
    if m.tsProxyTask <> invalid then owner = m.tsProxyTask.nodeId
    print "@" + FormatJson({id:id, owner:owner, generation:m.vodGen, tracks:m.tsAudioTracks, selected:m.tsActiveAudioIdx, manual:m.manualAudioSet, target:m.vodTargetAudioIdx, plays:m.plays, duration:m.vodDuration, serial:m.audioMenuPlaybackSerial, launches:m.launches, submode:m.menuSubMode, dirty:m.menuAudioDirty, chosen:m.video.audioTrack})
end sub
sub Main()
    SetupTask()
    old = m.tsProxyTask
    StartTsAudioProxy("http://next.invalid",{},"spa|spa",1)
    m.tsProxyTask.proxyUrl = "http://next.invalid"
    m.tsProxyTask.detectedTracksJson = ReverseJson()
    m.tsProxyTask.selectedAudioIdx = 1
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    OnTsProxyReady(NewEvent(old,true))
    OnTsProxyError(NewEvent(old,"old-error"))
    OnTsProxyTracks(NewEvent(old,ForwardJson()))
    TraceTask("AT01-retired-same-gen")
    m.vodGen = 9
    OnTsProxyReady(NewEvent(m.tsProxyTask,true))
    OnTsProxyError(NewEvent(m.tsProxyTask,"old-gen"))
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    OnVodDurDone(NewEvent(m.vodDurTask,999))
    TraceTask("AT01-retired-gen")
    SetupTask()
    m.tsProxyTask.detectedTracksJson = ReverseJson()
    m.tsProxyTask.selectedAudioIdx = 1
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ForwardJson()))
    TraceTask("AT02-stale-json")
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    TraceTask("AT02-current")
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    TraceTask("AT02-repeat")
    SetupTask()
    m.tsProxyTask.detectedTracksJson = ReverseJson()
    m.tsProxyTask.selectedAudioIdx = invalid
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    TraceTask("AT03-invalid")
    m.tsProxyTask.selectedAudioIdx = 2
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    TraceTask("AT03-outside")
    m.tsProxyTask.selectedAudioIdx = -1
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    TraceTask("AT03-minus-one")
    m.tsProxyTask.selectedAudioIdx = 0
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    TraceTask("AT03-in-range")
    SetupTask()
    m.tsProxyTask.selectedAudioIdx = 1
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ForwardJson()))
    TraceTask("AT03-before-mixed")
    ' Intercalado hipotético entre las escrituras productivas índice/JSON.
    m.tsProxyTask.selectedAudioIdx = 0
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ForwardJson()))
    TraceTask("AT03-mixed-old-json")
    m.tsProxyTask.detectedTracksJson = RemainingJson()
    OnTsProxyTracks(NewEvent(m.tsProxyTask,RemainingJson()))
    TraceTask("AT03-coherent-after")
    SetupTask()
    old = m.tsProxyTask
    OnTsProxyReady(NewEvent(old,true))
    OnTsProxyReady(NewEvent(old,true))
    TraceTask("AT04-duplicate-ready")
    OnTsProxyError(NewEvent(old,"failure"))
    OnTsProxyError(NewEvent(old,"again"))
    OnTsProxyReady(NewEvent(old,true))
    OnTsProxyTracks(NewEvent(old,ForwardJson()))
    TraceTask("AT04-error-then-late")
    StartTsAudioProxy("http://new.invalid",{},"spa|spa",0)
    new = m.tsProxyTask
    new.proxyUrl = "http://new.invalid"
    OnTsProxyReady(NewEvent(old,true))
    OnTsProxyReady(NewEvent(new,true))
    StopTsProxy()
    OnTsProxyReady(NewEvent(new,true))
    TraceTask("AT04-stop-then-late")
    SetupTask()
    ' El oráculo externo concilia este reporte con el envío parcial AT05.
    m.tsProxyTask.detectedTracksJson = RemainingJson()
    m.tsProxyTask.selectedAudioIdx = 0
    OnTsProxyTracks(NewEvent(m.tsProxyTask,RemainingJson()))
    TraceTask("AT05-observed-before-error")
    OnTsProxyError(NewEvent(m.tsProxyTask,"partial-send"))
    TraceTask("AT05-after-error")
    SetupTask()
    m.manualAudioSet = true
    old = m.tsProxyTask
    RenderPlayerMenu()
    LaunchVodStream("http://replacement.invalid",{},"ts")
    TraceTask("AS03-new-producer")
    OnTsProxyTracks(NewEvent(old,ForwardJson()))
    OnTsProxyReady(NewEvent(old,true))
    OnTsProxyError(NewEvent(old,"retired"))
    TraceTask("AS03-late")
    m.tsProxyTask.detectedTracksJson = "[]"
    m.tsProxyTask.selectedAudioIdx = -1
    OnTsProxyTracks(NewEvent(m.tsProxyTask,"[]"))
    TraceTask("AS03-empty")
    SetupTask()
    m.video.availableAudioTracks = NativeForward()
    m.video.audioTrack = "native-b"
    RenderPlayerMenu()
    StartTsAudioProxy("http://replacement.invalid",{},"spa|spa",1)
    m.tsProxyTask.detectedTracksJson = ReverseJson()
    m.tsProxyTask.selectedAudioIdx = 1
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ReverseJson()))
    handled = HandleMenuKey("OK")
    TraceTask("AS04-new-producer-confirm")
    handled = HandleMenuKey("OK")
    TraceTask("AS04-second-confirm")
    SetupTask()
    RenderPlayerMenu()
    StartTsAudioProxy("http://replacement.invalid",{},"spa|spa",1)
    m.tsProxyTask.detectedTracksJson = ForwardJson()
    OnTsProxyTracks(NewEvent(m.tsProxyTask,ForwardJson()))
    handled = HandleMenuKey("OK")
    TraceTask("AS04-same-list-new-producer")
    handled = HandleMenuKey("OK")
    TraceTask("AS04-ts-second-confirm")
end sub


sub StartTsAudioProxy(url as String, headers as Dynamic, audioInfo as String, targetIdx as Integer)
    StopTsProxy()
    t = MockProxyTask()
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
    if m.tsProxyTask <> invalid
        m.tsProxyTask.UnobserveField("ready")
        m.tsProxyTask.UnobserveField("error")
        m.tsProxyTask.UnobserveField("detectedTracksJson")
        m.tsProxyTask.stopReq = true
        m.tsProxyTask.control = "STOP"
        m.tsProxyTask = invalid
    end if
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

sub OnVodDurDone(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.vodDurTask = invalid then return
    if not src.isSameNode(m.vodDurTask) then return
    if src.generation <> m.vodGen then return
    dur = event.GetData()
    if dur <> invalid and dur > 60
        m.vodDuration = dur
        if m.osdMode = "vod"
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
        end if
    end if
end sub

sub LaunchVodStream(url as String, headers as Dynamic, fmt as String)
    StopVodDurTask()
    m.tsSelectable = (fmt = "ts" and Left(LCase(url), 7) = "http://")
    m.tsActiveAudioIdx = 0
    m.vodDirectUrl = url
    m.vodDirectHeaders = headers
    m.tsAudioTracks = invalid
    useProxy = false
    if m.tsSelectable
        tokens = VodVariantAudioTokens()
        if tokens.Count() > 1
            if m.vodTargetAudioIdx >= 0
                useProxy = true
            else
                audStr = ""
                if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
                    audStr = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo)
                end if
                if AudioTokenPenalty(tokens[0]) > 200 and VodAudioPenalty(audStr) <= 200
                    useProxy = true
                end if
            end if
        end if
    end if
    if useProxy
        audStr = ""
        if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            audStr = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo)
        end if
        StartTsAudioProxy(url, headers, audStr, m.vodTargetAudioIdx)
    else
        StopTsProxy()
        PlayUrl(url, headers, false, fmt)
    end if
    if fmt = "ts" and (m.vodDuration = invalid or m.vodDuration <= 60)
        StartVodDurTask(url, headers)
    end if
end sub

function VodAudioPenalty(audioText as String) as Integer
    a = LCase(audioText).Trim()
    if a = "" then return 0
    norm = a.Replace("/", ",").Replace("|", ",").Replace(";", ",")
    tokens = norm.Split(",")
    best = 9999
    for each tk in tokens
        p = AudioTokenPenalty(tk)
        if p < best then best = p
    end for
    if best = 9999 then return AudioTokenPenalty(a)
    return best
end function
