function NewMenuVisual(kind as String) as Object
    return {kind:kind,children:[],CreateChild:CreateMenuVisual,GetChildren:MenuChildren,RemoveChildren:RemoveMenuChildren}
end function
function CreateMenuVisual(kind as String) as Object
    child = NewMenuVisual(kind)
    m.children.Push(child)
    return child
end function
function MenuChildren(count as Integer,start as Integer) as Object
    return m.children
end function
sub RemoveMenuChildren(children as Object)
    m.children = []
end sub
function FormatMenuText(value as String,size as Integer,bold as Boolean) as String
    return ""
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(condition as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
function BuildPlayerMenuRows() as Object
    if m.customMenuRows <> invalid then return m.customMenuRows
    return [{label:"Idioma",val:"Español",hasSub:true},{label:"Subtítulos",val:"Apagados",hasSub:true}]
end function
function GetSubListForMode(mode as String) as Object
    if mode = "audio" and m.customAudioRows <> invalid then return m.customAudioRows
    if mode = "audio" then return [{label:"Español",kind:"native",active:true},{label:"Inglés",kind:"native",active:false}]
    if mode = "subs" then return [{label:"Apagados",kind:"off",active:true,offConfirmed:true},{label:"Español",kind:"native",active:false}]
    return [{label:"Completa",active:true},{label:"Original",active:false}]
end function
function AudioMenuKey(items as Object) as String
    return "owner-roster"
end function
sub RememberSubtitleMenu()
    m.subtitleRosterReads++
end sub
function VisibleMenuFrames() as Object
    frames = []
    for each child in m.playerMenu.children
        if child.kind = "FocusFrame" and child.visible <> false then frames.Push(child)
    end for
    return frames
end function
function FocusMatches(x as Integer,y as Integer,w as Integer,h as Integer) as Boolean
    frames = VisibleMenuFrames()
    if frames.Count() <> 1 then return false
    frame = frames[0]
    return frame.translation[0] = x and frame.translation[1] = y and frame.frameWidth = w and frame.frameHeight = h
end function
function HasMenuLabel(value as String) as Boolean
    for each child in m.playerMenu.children
        if child.kind = "Label" and child.text = value then return true
    end for
    return false
end function
function OldPillFocusPresent() as Boolean
    for each child in m.playerMenu.children
        if child.kind = "Poster" and child.uri = "pkg:/images/ui/pill_white.9.png" and child.blendColor = "0x39BBFF66" then return true
    end for
    return false
end function
sub Main()
    m.failures = 0
    m.playerMenu = NewMenuVisual("Group")
    m.top = {channelName:"Fixture"}
    m.menuOpen = true : m.osdMode = "live"
    m.menuCursor=0 : m.menuSubCursor=0 : m.menuSubMode=""
    m.subtitleRosterReads=0
    RenderPlayerMenu()
    ' Integrated dock x=555 y=450, first row starts y=544.
    check_value("Main menu has one rectangular focus outline",true,FocusMatches(577,540,766,58))
    check_value("Former rounded focus indicator not present",false,OldPillFocusPresent())
    m.menuCursor=1
    RenderPlayerMenu()
    check_value("Moving main selection replaces the single outline",true,FocusMatches(577,596,766,58))
    m.menuSubMode="screen" : m.menuSubCursor=1
    RenderPlayerMenu()
    ' Combined panels start x=248, sub starts x=1082.
    check_value("Submenu receives the only focus outline",true,FocusMatches(1102,596,550,58))
    check_value("Active track label independent of focused submenu row",true,HasMenuLabel("Activa: Completa") and HasMenuLabel("Original") and m.menuCursor=1 and m.menuSubCursor=1)
    check_value("No rounded outline survives submenu rebuild",false,OldPillFocusPresent())
    m.osdMode="vod" : m.menuSubMode="audio" : m.menuSubCursor=1
    RenderPlayerMenu()
    check_value("VOD audio panel focuses only selected row",true,FocusMatches(205,584,720,68))
    check_value("Audio active badge remains a separate confirmed label",true,HasMenuLabel("ACTIVA") and HasMenuLabel("Inglés"))
    m.menuSubMode="subs" : m.menuSubCursor=1
    RenderPlayerMenu()
    check_value("VOD subtitle panel moves unique outline between columns",true,FocusMatches(995,584,720,68))
    check_value("Subtitle active/off labels and roster ownership remain unchanged",true,HasMenuLabel("APAGADOS") and m.subtitleRosterReads=1 and m.menuSubCursor=1)
    if CheckMenuGeometry()
        CheckMenuSafeArea()
        m.menuSubMode="" : RenderPlayerMenu()
        check_value("VOD options use an integrated lower band",true,IntegratedMenuSurface())
        m.menuSubMode="audio" : RenderPlayerMenu()
        check_value("Track options share the integrated lower band without floating cards",true,IntegratedMenuSurface())
    end if
    m.menuOpen=false
    RenderPlayerMenu()
    check_value("Closing menu removes all visual focus nodes",true,not m.playerMenu.visible and VisibleMenuFrames().Count()=0 and m.playerMenu.children.Count()=0)
    print "FAILURES=";m.failures
end sub

function MenuLeavesCaptionArea() as Boolean
    for each child in m.playerMenu.children
        y = 0
        if child.translation <> invalid then y = child.translation[1]
        height = child.height
        if child.kind = "FocusFrame" then height = child.frameHeight
        if height <> invalid and y + height > 790 then return false
    end for
    return true
end function
sub CheckMenuSafeArea()
    m.osdMode = "vod"
    m.menuSubMode = ""
    m.customMenuRows = []
    for i = 1 to 10
        m.customMenuRows.Push({label:"Fila " + i.ToStr(),val:"Valor",hasSub:false})
    end for
    m.menuCursor = 9
    RenderPlayerMenu()
    check_value("Long VOD menu stays above caption area", true, MenuLeavesCaptionArea())
    check_value("Long VOD menu scrolls to focused row without drawing every row", true, HasMenuLabel("Fila 10") and not HasMenuLabel("Fila 1") and VisibleMenuFrames().Count() = 1)
    m.customMenuRows = invalid
    m.customAudioRows = []
    for i = 1 to 10
        m.customAudioRows.Push({label:"Pista " + i.ToStr(),kind:"native",active:i=1})
    end for
    m.menuSubMode = "audio"
    m.menuSubCursor = 9
    RenderPlayerMenu()
    check_value("Long track panel and scrim leave subtitle region unobstructed", true, MenuLeavesCaptionArea())
    check_value("Scrolling track panel retains focused last native language", true, HasMenuLabel("Pista 10") and not HasMenuLabel("Pista 1") and VisibleMenuFrames().Count()=1)
    m.customMenuRows = [{id:"quality",label:"Calidad",val:"720p (Única disponible)",hasSub:false}]
    m.menuCursor = 0
    m.menuSubMode = "quality"
    RenderPlayerMenu()
    check_value("Quality submenu closes when alternatives disappear", true, m.menuSubMode="" and VisibleMenuFrames().Count()=1)
end sub

function IntegratedMenuSurface() as Boolean
    surfaces=0
    for each child in m.playerMenu.children
        if child.kind="Poster" and child.uri="pkg:/images/ui/card_white.9.png" then return false
        if child.kind="Rectangle" and child.width=1920 and child.height=340 and child.translation[1]=450
            if child.color="0x08132199" then return false
            surfaces++
        end if
        if child.kind="Rectangle" and child.width=760 and child.color="0x101F38FF" then return false
    end for
    for each child in m.playerMenu.children
        if child.translation=invalid or child.translation[1]<450 then return false
    end for
    return surfaces=1 and VisibleMenuFrames().Count()=1 and MenuLeavesCaptionArea()
end function
