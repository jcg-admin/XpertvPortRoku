function EventData() as String
    return m.value
end function
function FixtureScene() as Object
    return m.scene
end function
sub CountFocus(value as Boolean)
    m.focusCount += 1
end sub
function SafeStr(value as Dynamic) as String
    return value
end function
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RunReturnCheck(owner as Integer, section as String)
    m.NAV = [{id:"history"}, {id:"search"}, {id:"settings"}]
    m.region = "nav"
    m.navIdx = owner
    m.section = section
    m.navCursor = 2
    m.items = ["synthetic-row"]
    m.top = {scene:{showSettings:false}, GetScene:FixtureScene}
    m.itemTask = {control:"RUN"}
    m.searchTask = {control:"RUN"}
    priorCatalog = m.itemTask
    priorSearch = m.searchTask
    m.homeScreen = {visible:true, focusCount:0, SetFocus:CountFocus}
    m.settingsScreen = {visible:true}
    EnterContent()
    OnSettingsAction({value:"close",GetData:EventData})
    check_value(section + " keeps its content identity", section, m.section)
    check_value(section + " returns rail cursor to active section", owner, m.navCursor)
    check_value(section + " retains catalog rows", "synthetic-row", m.items[0])
    check_value(section + " returns focus once", true, m.homeScreen.focusCount = 1 and not m.settingsScreen.visible)
    check_value(section + " keeps request retirement", true, m.top.scene.showSettings and m.itemTask = invalid and m.searchTask = invalid and priorCatalog.control = "STOP" and priorSearch.control = "STOP")
end sub
sub Main()
    m.failures = 0
    RunReturnCheck(0, "history")
    RunReturnCheck(1, "search")
    print "FAILURES="; m.failures
end sub
