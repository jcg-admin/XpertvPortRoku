function CreateVisual(kind as String) as Object
    child = {kind:kind}
    m.children.Push(child)
    return child
end function
function ThemeFont(size as Integer, bold as Boolean) as String
    return "fixture-font"
end function
function THEME_TEXT() as String
    return "0xFFFFFFFF"
end function
function THEME_MUTED() as String
    return "0xFFFFFFFF"
end function
function THEME_ACCENT() as String
    return "0xFFFFFFFF"
end function
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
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
    print "FAILURES="; m.failures
end sub

function ContainsText(panel as Object, fragment as String) as Boolean
    for each child in panel.children
        if Instr(1, SafeStr(child.text), fragment) > 0 then return true
    end for
    return false
end function
