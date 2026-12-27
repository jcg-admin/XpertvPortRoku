sub CycleSub()
    n = 0
    if m.vodSubs <> invalid then n = m.vodSubs.Count()
    if n = 0
        FlashAV("Sin subtítulos")
        return
    end if
    m.subLangIdx = m.subLangIdx + 1
    if m.subLangIdx >= n
        m.subLangIdx = -1
        SubOff()
        FlashAV("Subtítulos: Off")
    else
        sub_ = m.vodSubs[m.subLangIdx]
        lang = SafeStr(sub_.lang)
        FlashAV("Subtítulos: " + LangName(lang))
        LoadSub(SafeStr(sub_.url))
    end if
end sub
function CreateSubtitleCache() as Object
    cache = {}
    ' La ruta y la consulta identifican el recurso con su capitalización.
    cache.SetModeCaseSensitive()
    return cache
end function
sub ResetSubContent()
    SubOff()
    m.subLangIdx = -1
    m.subCache = CreateSubtitleCache()
    m.vodSubs = []
end sub
sub SubOff()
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
sub LoadSub(url as String)
    SubOff()
    if url = "" then return
    cached = m.subCache[url]
    if cached <> invalid
        m.subCues = cached
        m.subGroup.visible = true
        RenderSubAt(SubtitlePosition())
        return
    end if
    task = CreateObject("roSGNode", "SubtitleTask")
    if task = invalid
        FlashAV("No se pudieron cargar los subtítulos")
        return
    end if
    task.url = url
    if not task.ObserveField("cues", "OnSrtParsed")
        FlashAV("No se pudieron cargar los subtítulos")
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
    m.srtTask = invalid
    src.UnobserveField("cues")
    cues = event.GetData()
    if cues = invalid then cues = []
    if cues.Count() > 0 then m.subCache[src.url] = cues
    m.subCues = cues
    m.subCueIdx = 0
    if cues.Count() = 0
        FlashAV("Subtítulo vacío")
        m.subGroup.visible = false
        return
    end if
    m.subGroup.visible = true
    RenderSubAt(SubtitlePosition())
end sub
function SubtitlePosition() as Dynamic
    position = m.video.position
    if position = invalid then return 0
    return position
end function
sub RenderSubAt(posn as Dynamic)
    if m.subLangIdx < 0 or m.subCues.Count() = 0 then return
    look = posn - m.subOffset
    ' Al retroceder, una cue anterior puede solapar a la cue actual.
    if m.lastSubtitleTime <> invalid and look < m.lastSubtitleTime then m.subCueIdx = 0
    m.lastSubtitleTime = look
    if m.subCueIdx >= m.subCues.Count() then m.subCueIdx = 0
    if m.subCues[m.subCueIdx].s > look then m.subCueIdx = 0
    txt = ""
    i = m.subCueIdx
    while i < m.subCues.Count()
        c = m.subCues[i]
        if look < c.s
            exit while
        else if look <= c.e
            txt = c.t
            m.subCueIdx = i
            exit while
        end if
        i = i + 1
    end while
    if m.subLabel.text <> txt
        m.subLabel.text = txt
        m.subShadow.text = txt
    end if
end sub
