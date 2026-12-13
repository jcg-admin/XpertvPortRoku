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

function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    return val.ToStr()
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
    if type(payload) = "String" or type(payload) = "roString" then node.detectedTracksJson = payload
    return {node: node, payload: payload, GetRoSGNode: EventNode, GetData: EventData}
end function
sub FlashAV(message as String)
    m.flash = message
end sub
sub PlayVodUrlAt(idx as Integer)
    m.launches = m.launches + 1
end sub
sub RenderPlayerMenu()
    m.renders = m.renders + 1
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
sub ShowCase(name, choices)
    print "@" + FormatJson({id: name, choices: choices, nativeId: m.video.audioTrack, target: m.vodTargetAudioIdx, manual: m.manualAudioSet, auto: m.autoAudioPicked, launches: m.launches, renders: m.renders, generation: m.vodGen, tsTracks: m.tsAudioTracks, activeTs: m.tsActiveAudioIdx})
end sub
sub Main()
    InitializeCase()
    m.video.availableAudioTracks = NativeForward()
    m.video.audioTrack = "native-a"
    oldChoices = GetAudioChoices()
    m.video.availableAudioTracks = NativeReverse()
    ApplyAudioChoice(oldChoices[1])
    ShowCase("A01-native-reorder", GetAudioChoices())

    InitializeCase()
    m.video.availableAudioTracks = NativeForward()
    savedChoices = GetAudioChoices()
    staleChoice = savedChoices[0]
    m.video.availableAudioTracks = [{Track: "native-b", Language: "spa"}]
    ApplyAudioChoice(staleChoice)
    ShowCase("A02-native-disappearance", GetAudioChoices())

    InitializeCase()
    m.video.availableAudioTracks = NativeForward()
    savedChoices = GetAudioChoices()
    staleChoice = savedChoices[0]
    m.vodGen = 9
    m.video.content = {url: "successor"}
    m.video.availableAudioTracks = NativeForward()
    ApplyAudioChoice(staleChoice)
    ShowCase("A03-native-reused-id-generation", GetAudioChoices())

    InitializeCase()
    m.tsSelectable = true
    OnTsProxyTracks(NewEvent(m.tsProxyTask, ForwardJson()))
    oldChoices = GetAudioChoices()
    OnTsProxyTracks(NewEvent(m.tsProxyTask, ReverseJson()))
    ApplyAudioChoice(oldChoices[0])
    ShowCase("A04-ts-reordered-snapshot", GetAudioChoices())

    InitializeCase()
    m.tsSelectable = true
    OnTsProxyTracks(NewEvent(m.tsProxyTask, ForwardJson()))
    oldChoices = GetAudioChoices()
    OnTsProxyTracks(NewEvent(m.tsProxyTask, RemainingJson()))
    ApplyAudioChoice(oldChoices[0])
    ShowCase("A05-ts-disappeared-snapshot", GetAudioChoices())

    InitializeCase()
    m.tsSelectable = true
    OnTsProxyTracks(NewEvent(m.tsProxyTask, ForwardJson()))
    OnTsProxyTracks(NewEvent(NewNode("retired", 8, 1), ReverseJson()))
    ShowCase("A06-ts-retired-node", GetAudioChoices())

    InitializeCase()
    m.tsSelectable = true
    OnTsProxyTracks(NewEvent(m.tsProxyTask, ForwardJson()))
    m.vodGen = 9
    OnTsProxyTracks(NewEvent(m.tsProxyTask, ReverseJson()))
    ShowCase("A07-ts-retired-generation", GetAudioChoices())

    InitializeCase()
    m.video.availableAudioTracks = NativeForward()
    m.video.content = invalid
    OnAvailableAudioTracks(NewEvent(NewNode("retired-video", 7, 0), NativeReverse()))
    ShowCase("A08-native-no-content", [])

    InitializeCase()
    m.video.availableAudioTracks = NativeForward()
    m.video.content = {url: "successor"}
    m.vodGen = 9
    OnAvailableAudioTracks(NewEvent(NewNode("retired-video", 8, 0), NativeReverse()))
    ShowCase("A09-native-late-with-successor", GetAudioChoices())

    InitializeCase()
    m.video.availableAudioTracks = NativeForward()
    m.video.audioTrack = "native-b"
    m.manualAudioSet = true
    OnAvailableAudioTracks(NewEvent(NewNode("retired-video", 7, 0), NativeReverse()))
    ShowCase("A10-native-manual-guard", GetAudioChoices())
end sub
