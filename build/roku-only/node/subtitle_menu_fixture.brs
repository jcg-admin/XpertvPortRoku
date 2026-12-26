function BuildPlayerMenuRows() as Object
    return [{id:"subs"}]
end function
function GetSubListForMode(mode as String) as Object
    return m.items
end function
sub ApplySubItemChoice(mode as String, item as Object)
    m.applied = item.trackId
end sub
sub ClosePlayerMenu()
end sub
sub QuickCycleRow(row as String, dir as Integer)
end sub
function AudioMenuKey(items as Object) as String
    return ""
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    if type(value) = "roString" or type(value) = "String" then return value
    return value.ToStr()
end function
sub RenderPlayerMenu()
    ' El generador incluye el registro productivo si existe en la revisión.
    m.menuSubItems = GetSubListForMode(m.menuSubMode)
    RememberRenderedSubtitleMenu()
end sub
sub Main()
    m.failures = 0
    m.menuOpen = true
    m.menuCursor = 0
    m.menuSubCursor = 1
    m.menuSubMode = "subs"
    m.video = {content:{}}
    m.audioMenuPlaybackSerial = 1
    m.items = [{kind:"off"}, {kind:"native", trackId:"A", label:"Español"}]
    RenderPlayerMenu()
    m.items[1] = {kind:"native", trackId:"B", label:"Español"}
    m.applied = ""
    keyTaken = HandleMenuKey("OK")
    check_value("Stale confirm must not select a replacement subtitle ID", "", m.applied)
    m.menuSubMode = "subs"
    m.items[1] = {kind:"native", trackId:"A", label:"Español"}
    RenderPlayerMenu()
    m.audioMenuPlaybackSerial = 2
    m.applied = ""
    keyTaken = HandleMenuKey("OK")
    check_value("Stale confirm must not cross playback attempts with equal tracks", "", m.applied)
    m.menuSubMode = "subs"
    keyTaken = HandleMenuKey("OK")
    check_value("Explicit re-confirmation selects current subtitle", "A", m.applied)
    m.menuSubMode = "subs"
    m.items[1] = {kind:"native", trackId:"B", label:"Español"}
    m.menuSubtitleKey = ""
    m.menuSubtitleDirty = false
    RenderPlayerMenu()
    keyTaken = HandleMenuKey("OK")
    check_value("Stable rendered subtitle selects on first confirm", "B", m.applied)
    print "FAILURES="; m.failures.ToStr()
end sub
