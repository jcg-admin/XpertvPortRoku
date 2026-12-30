function FindErrorNode(id as String) as Object
    if m.fields[id] = invalid
        m.fields[id] = {text:"", color:""}
        m.panel.children.Push(m.fields[id])
    end if
    return m.fields[id]
end function
sub ConfigureFixtureError(name as String, code as String, detail as String, choice as Integer)
    root = {fields:{}, panel:m.panel, FindNode:FindErrorNode}
    ApplyPlaybackErrorView(root, code, detail, choice)
    m.panel.selectedFill = root.fields.retryFill.color
    if choice = 1 then m.panel.selectedFill = root.fields.backFill.color
    if IncludeErrorFocus()
        m.panel.retryFocused = root.fields.retryFocus.visible
        m.panel.backFocused = root.fields.backFocus.visible
    end if
end sub
function CreateVisual(kind as String) as Object
    if kind <> "PlaybackErrorDialog" then return invalid
    m.children.Push({text:"Reintentar"})
    m.children.Push({text:"Volver al catálogo"})
    return {panel:m, CallFunc:ConfigureFixtureError}
end function
function IsDisplayed(panel as Object, message as String) as Boolean
    for each child in panel.children
        if child.text = message then return true
    end for
    return false
end function
sub Main()
    m.failures = 0
    m.vodErrorCode = "VOD-005"
    m.vodErrorChoice = 0
    panel = {children:[], CreateChild:CreateVisual}
    RenderVodErrorPanel(panel)
    help = Help_Get("VOD-005")
    copy = LCase(help.title + " " + help.description + " " + help.cause + " " + help.action)
    check_value("Generic VOD format error does not identify an unmeasured codec", true, IsDisplayed(panel, help.title) and Instr(1, copy, "hevc") = 0 and Instr(1, copy, "h.265") = 0 and Instr(1, copy, "h.264") = 0)
    check_value("Error help only suggests available actions", true, IsDisplayed(panel, help.action) and Instr(1, help.action, "Reintentar") > 0 and Instr(1, help.action, "Volver al catálogo") > 0 and Instr(1, copy, "variante") = 0)
    check_value("Panel buttons describe their destination", true, IsDisplayed(panel, "VOD-005") and IsDisplayed(panel, "Reintentar") and IsDisplayed(panel, "Volver al catálogo"))
    check_value("Other VOD load failures retain their existing help", "Error al cargar contenido", Help_Get("VOD-002").title)
    panel.children = []
    m.vodErrorCode = "VOD-002"
    m.vodErrorDetail = "vod_timeout_startup"
    RenderVodErrorPanel(panel)
    check_value("A known startup timeout describes the attempted stage", true, IsDisplayed(panel, "El video no inició a tiempo") and IsDisplayed(panel, "VOD-002"))
    panel.children = []
    m.vodErrorDetail = "vod_timeout_portal"
    RenderVodErrorPanel(panel)
    check_value("A source-resolution timeout does not blame the video decoder", true, IsDisplayed(panel, "La fuente tardó en responder"))
    panel.children = []
    m.vodErrorDetail = "untrusted fixture detail"
    RenderVodErrorPanel(panel)
    check_value("Unknown detail is neither echoed nor treated as measured timeout", true, IsDisplayed(panel, "Error al cargar contenido") and not IsDisplayed(panel, "untrusted fixture detail"))
    panel.children = []
    m.vodErrorCode = "https://fixture.invalid/video?token=SENTINEL"
    m.vodErrorDetail = "http_503://fixture.invalid/?token=SENTINEL"
    RenderVodErrorPanel(panel)
    check_value("Unknown input never echoes an endpoint or token", true, not ContainsText(panel, "fixture.invalid") and not ContainsText(panel, "SENTINEL"))
    m.vodErrorChoice = 1
    RenderVodErrorPanel(panel)
    check_value("The catalog action receives the blue focus fill", "0x174D76FF", panel.selectedFill)
    panel.children = []
    m.vodErrorDetail = "vod_timeout_buffering"
    RenderVodErrorPanel(panel)
    check_value("Buffering expiry explains sustained waiting rather than unsupported format", true, IsDisplayed(panel, "Se agotó el tiempo de carga del video") and not IsDisplayed(panel, "No se pudo reproducir este formato"))
    panel.children = []
    m.vodErrorDetail = "vod_timeout_alt_probe"
    RenderVodErrorPanel(panel)
    check_value("An alternate probe deadline names the missing confirmation", true, IsDisplayed(panel, "La fuente alternativa no respondió a tiempo") and IsDisplayed(panel, "VOD-002"))
    panel.children = []
    m.vodErrorDetail = "vod_timeout_initial_probe"
    RenderVodErrorPanel(panel)
    check_value("Initial probe expiry does not blame an alternate source", true, IsDisplayed(panel, "No se pudo comprobar la fuente a tiempo") and IsDisplayed(panel, "VOD-002"))
    if IncludeErrorFocus()
        m.vodErrorChoice = 1
        RenderVodErrorPanel(panel)
        check_value("Back selection shows only its rectangular focus", true, panel.backFocused and not panel.retryFocused)
        m.vodErrorChoice = 0
        RenderVodErrorPanel(panel)
        check_value("Retry selection retires back focus", true, panel.retryFocused and not panel.backFocused)
    end if
    if IncludeFourKHelp()
        panel.children = []
        m.vodErrorCode = "VOD-005"
        m.vodErrorDetail = "vod_4k_not_supported"
        RenderVodErrorPanel(panel)
        check_value("The known 4K detail explains that no compatible option was found", true, IsDisplayed(panel, "No se encontró una opción compatible") and ContainsText(panel, "4K") and IsDisplayed(panel, "VOD-005"))
        check_value("The 4K notice offers the catalog without promising a variant or requiring Bridge", true, ContainsText(panel, "Volver al catálogo") and not ContainsText(panel, "Bridge") and not ContainsText(panel, "vod_4k_not_supported"))
        panel.children = []
        m.vodErrorDetail = "vod_no_compatible_variant"
        RenderVodErrorPanel(panel)
        check_value("A confirmed non-UHD rejection explains no compatible option", true, IsDisplayed(panel, "No se encontró una opción compatible") and not ContainsText(panel, "4K") and ContainsText(panel, "Volver al catálogo"))
    end if
    if IncludeAccessHelp()
        m.vodErrorCode = "VOD-002"
        m.vodErrorDetail = "vod_probe_access_denied"
        panel.children = []
        RenderVodErrorPanel(panel)
        check_value("Owned access rejection has separate guidance", true, IsDisplayed(panel, "El servidor no autorizó esta fuente") and IsDisplayed(panel, "VOD-002"))
    end if
    print "FAILURES="; m.failures
end sub

function ContainsText(panel as Object, fragment as String) as Boolean
    for each child in panel.children
        if Instr(1, SafeStr(child.text), fragment) > 0 then return true
    end for
    return false
end function
