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
    return [{label:"Idioma",val:"Español",hasSub:true},{label:"Subtítulos",val:"Apagados",hasSub:true}]
end function
function GetSubListForMode(mode as String) as Object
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
    ' MAIN centered panel x=555 y=300, first row x=581 y=414.
    check_value("Main menu has one rectangular focus outline",true,FocusMatches(577,410,766,74))
    check_value("Former rounded focus indicator not present",false,OldPillFocusPresent())
    m.menuCursor=1
    RenderPlayerMenu()
    check_value("Moving main selection replaces the single outline",true,FocusMatches(577,484,766,74))
    m.menuSubMode="screen" : m.menuSubCursor=1
    RenderPlayerMenu()
    ' Combined panels start x=248, sub starts x=1082.
    check_value("Submenu receives the only focus outline",true,FocusMatches(1102,484,550,74))
    check_value("Active track label independent of focused submenu row",true,HasMenuLabel("Activa: Completa") and HasMenuLabel("Original") and m.menuCursor=1 and m.menuSubCursor=1)
    check_value("No rounded outline survives submenu rebuild",false,OldPillFocusPresent())
    m.osdMode="vod" : m.menuSubMode="audio" : m.menuSubCursor=1
    RenderPlayerMenu()
    check_value("VOD audio panel focuses only selected row",true,FocusMatches(205,314,720,76))
    check_value("Audio active badge remains a separate confirmed label",true,HasMenuLabel("ACTIVA") and HasMenuLabel("Inglés"))
    m.menuSubMode="subs" : m.menuSubCursor=1
    RenderPlayerMenu()
    check_value("VOD subtitle panel moves unique outline between columns",true,FocusMatches(995,314,720,76))
    check_value("Subtitle active/off labels and roster ownership remain unchanged",true,HasMenuLabel("APAGADOS") and m.subtitleRosterReads=1 and m.menuSubCursor=1)
    m.menuOpen=false
    RenderPlayerMenu()
    check_value("Closing menu removes all visual focus nodes",true,not m.playerMenu.visible and VisibleMenuFrames().Count()=0 and m.playerMenu.children.Count()=0)
    print "FAILURES=";m.failures
end sub
