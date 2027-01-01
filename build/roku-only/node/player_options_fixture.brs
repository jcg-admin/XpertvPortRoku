function BuildPlayerMenuRows() as Object
    return m.rows
end function
function GetSubListForMode(mode as String) as Object
    if m.panelFixture = true
        if mode = "audio" then return m.audioChoices
        if mode = "subs" then return m.captionChoices
    end if
    return [{id:"track",active:true}]
end function
function AudioMenuKey(rows as Object) as String
    return "fixture"
end function
sub RenderPlayerMenu()
    if m.panelFixture = true
        m.menuSubItems = GetSubListForMode(m.menuSubMode)
        if m.menuSubMode = "audio" then m.menuAudioKey = AudioMenuKey(m.menuSubItems)
        if m.menuSubMode = "subs" then m.menuSubtitleKey = SubtitleMenuKey(m.menuSubItems)
    end if
end sub
function SubtitleMenuKey(items as Object) as String
    return "fixture"
end function
sub QuickCycleRow(id as String, delta as Integer)
end sub
sub ApplySubItemChoice(mode as String, chosen as Object)
    m.appliedMode = mode
    m.appliedTrack = chosen.trackId
end sub
sub Main()
    m.failures = 0
    m.top = {menuOpen:true}
    m.menuOpen = true
    m.menuSubMode = "audio"
    m.menuSubCursor = 0
    m.menuCursor = 0
    m.rows = [{id:"audio",hasSub:true}]
    handled = HandleMenuKey("options")
    check_value("Options closes audio submenu and parent", false, m.top.menuOpen)
    m.menuOpen = true
    m.top.menuOpen = true
    m.menuSubMode = ""
    m.rows = []
    handled = HandleMenuKey("options")
    check_value("Options closes a menu even if rows have disappeared", false, m.top.menuOpen)
    m.menuOpen = true
    m.top.menuOpen = true
    m.menuSubMode = "audio"
    m.rows = [{id:"audio",hasSub:true}]
    handled = HandleMenuKey("back")
    check_value("Back returns to the menu parent", "", m.menuSubMode)
    check_value("Back keeps the parent menu open", true, m.top.menuOpen)
    if CheckEpisodeMenuAction() then CheckEpisodeActionEmission()
    if CheckMenuPauseOwner() then CheckMenuPauseAdmission()
    if CheckTrackPanel() then CheckTrackPanelFocus()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckMenuPauseAdmission()
    m.menuSubMode = ""
    m.rows = [{id:"playpause"}]
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.video = {state:"playing", control:"stop", content:{kind:"retired"}}
    handled = HandleMenuKey("play")
    check_value("Menu Play consumes the key without pausing a retired renderer", true, handled and m.video.control = "stop")
    m.vodSourceInstalled = true
    m.video.state = "finished"
    m.video.control = "stop"
    handled = HandleMenuKey("OK")
    check_value("Menu pause row does not command finished content", true, handled and m.video.control = "stop")
    m.video.state = "paused"
    handled = HandleMenuKey("OK")
    check_value("Menu pause row resumes an owned paused renderer", true, handled and m.video.control = "resume")
    m.menuSubMode = "audio"
    m.video.state = "playing" : m.video.control = "resume"
    handled = HandleMenuKey("play")
    check_value("Physical Play pauses owned VOD while audio submenu remains open", true, handled and m.video.control = "pause" and m.menuSubMode = "audio")
    m.video.state = "paused" : m.video.control = "pause"
    handled = HandleMenuKey("play")
    check_value("Physical Play resumes owned VOD from audio submenu", true, handled and m.video.control = "resume" and m.menuSubMode = "audio")
    m.video.state = "finished" : m.video.control = "stop"
    handled = HandleMenuKey("play")
    check_value("Submenu Play cannot command retired video", true, handled and m.video.control = "stop")
end sub

sub CheckTrackPanelFocus()
    m.panelFixture = true
    m.osdMode = "vod"
    m.menuOpen = true
    m.menuSubMode = "audio"
    m.menuSubCursor = 0
    m.rows = [{id:"audio",hasSub:true},{id:"subs",hasSub:true}]
    m.audioChoices = [{kind:"native",trackId:"spa",label:"Español",active:true},{kind:"native",trackId:"eng",label:"Inglés"}]
    m.captionChoices = [{kind:"off",trackId:"off",label:"Apagados",active:true,offConfirmed:true},{kind:"srt",trackId:"srt",label:"SRT"}]
    m.video = {content:{}}
    m.appliedMode = ""
    m.menuAudioDirty = false
    m.menuSubtitleDirty = false
    RenderPlayerMenu()
    HandleMenuKey("right")
    check_value("Right crosses from audio to captions without selecting", true, m.menuSubMode = "subs" and m.menuSubCursor = 0 and m.appliedMode = "")
    HandleMenuKey("down")
    HandleMenuKey("OK")
    check_value("OK applies focused subtitle and keeps integrated panel open", true, m.menuSubMode = "subs" and m.appliedMode = "subs" and m.appliedTrack = "srt")
    m.appliedMode = ""
    HandleMenuKey("left")
    check_value("Left crosses back to audio without selecting", true, m.menuSubMode = "audio" and m.menuSubCursor = 0 and m.appliedMode = "")
    HandleMenuKey("back")
    check_value("Back returns to playback menu without closing it", true, m.menuOpen and m.menuSubMode = "")
    if m.appliedTrack = "srt" then CheckTrackPanelRender()

end sub

function CreatePanelChild(kind as String) as Object
    child = {kind:kind}
    m.children.Push(child)
    return child
end function
function FormatMenuText(text as String, size as Integer, bold as Boolean) as Object
    return {size:size}
end function
function Tern(condition as Boolean, first as Dynamic, second as Dynamic) as Dynamic
    if condition then return first
    return second
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function THEME_ACCENT() as String
    return "0x174D76FF"
end function
function THEME_ACCENT_LT() as String
    return "0xA4DEFFFF"
end function
function THEME_MUTED() as String
    return "0x94A3B8FF"
end function
sub RememberSubtitleMenu()
    m.menuSubtitleKey = SubtitleMenuKey(m.menuSubItems)
end sub
function IsPanelDimension(value as Dynamic) as Boolean
    kind = LCase(Type(value))
    return kind = "integer" or kind = "roint" or kind = "longinteger" or kind = "rolonginteger" or kind = "float" or kind = "rofloat" or kind = "double" or kind = "rodouble"
end function
sub CheckTrackPanelRender()
    m.menuSubMode = "audio"
    m.menuSubCursor = 0
    m.audioChoices.Push({kind:"pending",label:"Actualizando", active:true, pending:true})
    m.audioChoices.Push({kind:"none",label:"Por defecto", active:true})
    m.playerMenu = {children:[], CreateChild:CreatePanelChild}
    RenderTrackPanel()
    audioTitle = false : subsTitle = false : confirmed = false : falseConfirmation = false
    inside = true
    confirmedRowY = PanelLabelY(m.playerMenu.children,"Español",false)
    for each child in m.playerMenu.children
        if child.text = "AUDIO" then audioTitle = true
        if child.text = "SUBTÍTULOS" then subsTitle = true
        if child.text = "Activa: Español" or (child.text = "ACTIVA" and child.translation[1] = confirmedRowY and child.translation[0] < 900) then confirmed = true
        if child.text = "Activa: Inglés" or child.text = "Activa: Actualizando" or child.text = "Activa: Por defecto" then falseConfirmation = true
        if child.text = "ACTIVA" and child.translation[0] < 900 and child.translation[1] <> confirmedRowY then falseConfirmation = true
        if child.translation <> invalid
            width = child.width : height = child.height
            if child.kind = "FocusFrame"
                width = child.frameWidth : height = child.frameHeight
            end if
            if not IsPanelDimension(width) or not IsPanelDimension(height)
                inside = false
            else if not IsPanelDimension(child.translation[0]) or not IsPanelDimension(child.translation[1])
                inside = false
            else
                if width <= 0 or height <= 0 then inside = false
                if child.translation[0] < 0 or child.translation[0] + width > 1920 then inside = false
                if child.translation[1] < 0 or child.translation[1] + height > 1080 then inside = false
            end if
        end if
    end for
    check_value("Native panel projects both column headings simultaneously", true, audioTitle and subsTitle)
    check_value("Only observed native track receives active mark, not unknown or pending", true, confirmed and not falseConfirmation)
    check_value("All track panel nodes remain in FHD bounds", true, inside)
    if CheckTrackBadges() then CheckSeparateTrackBadges()
end sub

sub CheckEpisodeActionEmission()
    m.menuOpen = true : m.top.menuOpen = true : m.menuSubMode = "" : m.menuCursor = 0
    request = {epoch:4,contentId:"child",seriesId:"season",targetId:"next",direction:"next"}
    m.rows = [{id:"nextEpisode",episode:request,hasSub:false}]
    m.menuRows = m.rows
    handled = HandleMenuKey("OK")
    check_value("OK emits the concrete episode envelope and closes its menu", true, handled and not m.top.menuOpen and m.top.episodeAction.targetId = "next" and m.top.episodeAction.epoch = 4)
    m.menuOpen = true : m.top.menuOpen = true : m.menuCursor = 0
    m.top.episodeAction = invalid : m.top.menuAction = ""
    m.menuRows = [{id:"nextEpisode",episode:request,hasSub:false}]
    m.rows = [{id:"exit",hasSub:false}]
    handled = HandleMenuKey("OK")
    check_value("Retired episode row cannot turn into an exit or another action", true, handled and m.top.menuOpen and m.top.episodeAction = invalid and m.top.menuAction = "")
    m.menuRows = [{id:"quality",hasSub:true}]
    m.rows = [{id:"nextEpisode",episode:request,hasSub:false}]
    handled = HandleMenuKey("OK")
    check_value("A newly inserted next episode cannot consume a click on the old quality row", true, handled and m.top.menuOpen and m.top.episodeAction = invalid)
end sub

function PanelLabelY(nodes as Object,text as String,rightColumn as Boolean) as Integer
    for each child in nodes
        if child.text = text and child.translation <> invalid
            if rightColumn and child.translation[0] > 900 then return Int(child.translation[1])
            if not rightColumn and child.translation[0] < 900 then return Int(child.translation[1])
        end if
    end for
    return -1
end function
function BadgeAt(nodes as Object, text as String, xLimit as Integer, y as Integer, rightColumn as Boolean) as Boolean
    for each child in nodes
        if child.text = text and child.translation <> invalid
            if child.translation[1] = y
                if rightColumn and child.translation[0] > xLimit then return true
                if not rightColumn and child.translation[0] < xLimit then return true
            end if
        end if
    end for
    return false
end function
sub CheckSeparateTrackBadges()
    m.audioChoices.Push({kind:"unavailable",label:"Sin audio",active:false})
    m.playerMenu.children = []
    RenderTrackPanel()
    nodes = m.playerMenu.children
    spanishY = PanelLabelY(nodes,"Español",false)
    pendingY = PanelLabelY(nodes,"Actualizando",false)
    unavailableY = PanelLabelY(nodes,"Sin audio",false)
    offY = PanelLabelY(nodes,"Apagados",true)
    check_value("Confirmed native language has separate right-side active badge", true, spanishY >= 0 and BadgeAt(nodes,"ACTIVA",900,spanishY,false) and BadgeAt(nodes,"Español",900,spanishY,false))
    ' La banda sólo dibuja tres filas. La última debe aparecer al navegar,
    ' no como una cuarta o quinta fila fuera de la ventana visible.
    pendingVisible = pendingY >= 0 and unavailableY = -1 and BadgeAt(nodes,"CARGANDO",900,pendingY,false) and not BadgeAt(nodes,"ACTIVA",900,pendingY,false)
    for index = 1 to 4
        HandleMenuKey("down")
    end for
    m.playerMenu.children = []
    RenderTrackPanel()
    scrolled = m.playerMenu.children
    pendingScrolledY = PanelLabelY(scrolled,"Actualizando",false)
    unavailableScrolledY = PanelLabelY(scrolled,"Sin audio",false)
    defaultScrolledY = PanelLabelY(scrolled,"Por defecto",false)
    unavailableFocused = false
    for each child in scrolled
        if child.kind = "FocusFrame" and child.translation[0] < 900 and child.translation[1] = unavailableScrolledY - 4 then unavailableFocused = true
    end for
    scrolledVisible = m.menuSubCursor = 4 and unavailableFocused and PanelLabelY(scrolled,"Español",false) = -1 and pendingScrolledY >= 0 and unavailableScrolledY >= 0 and BadgeAt(scrolled,"CARGANDO",900,pendingScrolledY,false) and BadgeAt(scrolled,"NO DISP.",900,unavailableScrolledY,false) and not BadgeAt(scrolled,"ACTIVA",900,pendingScrolledY,false) and not BadgeAt(scrolled,"ACTIVA",900,unavailableScrolledY,false) and defaultScrolledY >= 0 and not BadgeAt(scrolled,"ACTIVA",900,defaultScrolledY,false)
    check_value("Pending and unavailable states receive distinct badges", true, pendingVisible and scrolledVisible and m.appliedMode = "")
    m.menuSubCursor = 0
    check_value("Off state has its own badge in the caption column", true, offY >= 0 and BadgeAt(nodes,"APAGADOS",900,offY,true))
    languageLabel = invalid : activeBadge = invalid
    for each child in nodes
        if child.text = "Español" and child.translation[0] < 900 then languageLabel = child
        if child.text = "ACTIVA" and child.translation[0] < 900 then activeBadge = child
    end for
    separated = false
    if languageLabel <> invalid and activeBadge <> invalid
        separated = languageLabel.translation[0] + languageLabel.width < activeBadge.translation[0]
    end if
    check_value("Long language label cannot cover the separate evidence badge", true, separated)
    m.captionChoices[0].active = false
    m.captionChoices[1].active = true
    m.playerMenu.children = []
    RenderTrackPanel()
    externalY = PanelLabelY(m.playerMenu.children,"SRT",true)
    check_value("Selected external caption is not labeled as effective native rendering", true, externalY >= 0 and BadgeAt(m.playerMenu.children,"ELEGIDA",900,externalY,true) and not BadgeAt(m.playerMenu.children,"ACTIVA",900,externalY,true))
    m.menuSubCursor = 1
    m.playerMenu.children = []
    RenderTrackPanel()
    spanishY = PanelLabelY(m.playerMenu.children,"Español",false)
    englishY = PanelLabelY(m.playerMenu.children,"Inglés",false)
    check_value("Moving focus to an unconfirmed language never moves the active badge", true, spanishY >= 0 and englishY >= 0 and BadgeAt(m.playerMenu.children,"ACTIVA",900,spanishY,false) and not BadgeAt(m.playerMenu.children,"ACTIVA",900,englishY,false))
end sub
