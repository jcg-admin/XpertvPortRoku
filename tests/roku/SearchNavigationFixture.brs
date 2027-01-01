function SourceOf()
    return m.source
end function
function SameDialog(other)
    return m.id = other.id
end function
sub Unobserve(field)
end sub
sub CountFocus(enabled)
    m.focusCount = m.focusCount + 1
end sub
sub ShowSearchDialog()
    m.searchDlg = {id:"search", IsSameNode:SameDialog, UnobserveField:Unobserve}
end sub
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
function IsLiveSection(id as String) as Boolean
    return id = "vivo"
end function
sub ClosePlayer()
    m.player.visible = false
end sub
sub RunSearch(term)
    m.submitted = term
end sub
sub CloseSearch(text, cancel)
    m.searchText = text
    m.searchDlg.text = text
    m.searchCancel = cancel
    OnSearchClosed({source:m.searchDlg, GetRoSGNode:SourceOf, GetField:CloseEventField})
end sub
sub Main()
    m.failures = 0
    m.NAV = [{id:"history"}, {id:"search"}]
    m.region = "nav"
    m.navIdx = 0
    m.player = {visible:false}
    m.navCursor = 1
    m.section = "history"
    m.top = {focusCount:0, SetFocus:CountFocus}
    m.submitted = ""
    m.items = ["synthetic-row"]
    EnterContent()
    check_value("opening search preserves active section", "history", m.section)
    CloseSearch("ignored", true)
    check_value("cancel preserves prior content owner", 0, m.navIdx)
    check_value("cancel keeps existing rows", "synthetic-row", m.items[0])
    check_value("cancel restores focus once", 1, m.top.focusCount)
    EnterContent()
    CloseSearch("", false)
    check_value("empty search keeps original section", "history", m.section)
    EnterContent()
    CloseSearch("example", false)
    check_value("accepted search selects search section", "search", m.section)
    check_value("accepted search submits exactly its term", "example", m.submitted)
    print "FAILURES=";m.failures
end sub

function CloseEventField() as String
    return "wasClosed"
end function
