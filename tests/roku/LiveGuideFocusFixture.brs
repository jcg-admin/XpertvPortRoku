function GetCatId(category as Object) as Integer
    return category.id
end function
sub CalculateFullPanelWidth(mode as String)
    m.widthMode = mode
end sub
sub RenderFullLivePanel()
    m.renders += 1
end sub
sub CloseFullLivePanel()
    m.fullPanelMode = ""
end sub
sub ConfigureGuide(section as String, mode as String, favoriteFocus as Boolean)
    m.NAV = [{id:section}]
    m.navIdx = 0
    m.categories = [{id:10}, {id:20}]
    m.catIdx = 1
    m.fullPanelMode = mode
    m.fullPanelFavFocus = favoriteFocus
    m.fullPanelPositions = {}
    m.fullPanelCursor = 3
    m.fullPanelWaiting = true
    m.renders = 0
    m.widthMode = ""
    m.player = {menuOpen:false}
    m.items = ["first", "second", "third", "fourth"]
end sub
sub ExerciseReturn(key as String)
    ConfigureGuide("vivo", "channels", false)
    Handled = HandleFullLiveKey(key)
    check_value(key + " returns to category guide", true, Handled and m.fullPanelMode = "categories")
    check_value(key + " remembers row for selected category", 3, m.fullPanelPositions["20"])
    check_value(key + " resets waiting and focuses the category", true, not m.fullPanelWaiting and m.fullPanelCursor = 1)
    check_value(key + " renders once with category width", true, m.renders = 1 and m.widthMode = "categories")
end sub
function IsLocked(item as Object) as Boolean
    return false
end function
function IsCatAdult(category as Object) as Boolean
    return false
end function
function ToggleFavItem(item as Object) as Boolean
    m.toggled.Push(item.name)
    return true
end function
sub ShowFavToast(message as String)
end sub
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
function SafeStr(value as Dynamic) as String
    return value
end function
sub ExerciseFullscreenOptions(state as String, expected as Integer)
    ConfigureGuide("vivo", "loading", false)
    m.gridState = state
    m.gridIdx = 0
    m.items = [{name:"Visible channel before category change"}]
    m.toggled = []
    Handled = HandleFullLiveKey("back")
    Handled = HandleFullLiveKey("back")
    Handled = HandleFullLiveKey("options")
    check_value("Options only mutates a current channel: " + state, expected, m.toggled.Count())
end sub
sub Main()
    m.failures = 0
    ExerciseReturn("back")
    ExerciseReturn("left")
    ConfigureGuide("vivo", "loading", false)
    Handled = HandleFullLiveKey("back")
    check_value("Back from loading returns without saving a channel row", true, Handled and m.fullPanelMode = "categories" and m.fullPanelPositions.Count() = 0)
    ConfigureGuide("vivo", "channels", true)
    Handled = HandleFullLiveKey("left")
    check_value("Left first leaves the favorite affordance", true, Handled and m.fullPanelMode = "channels" and not m.fullPanelFavFocus)
    ExerciseFullscreenOptions("loading", 0)
    ExerciseFullscreenOptions("error", 0)
    ExerciseFullscreenOptions("ready", 1)
    print "FAILURES="; m.failures
end sub
