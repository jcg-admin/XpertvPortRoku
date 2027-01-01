function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function EventNode() as Object
    return m.sender
end function

function EventValue() as Dynamic
    return m.value
end function

function DialogMatches(other as Object) as Boolean
    return m.id = other.id
end function

sub ClearWatch(field as String)
    m.removed.Push(field)
end sub

sub FocusHome(active as Boolean)
    m.focusCount = m.focusCount + 1
end sub

sub RunSearch(query as String)
    m.submitted.Push(query)
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

function MakeEvent(sender as Object, value as Dynamic) as Object
    return {sender:sender, value:value, GetRoSGNode:EventNode, GetData:EventValue, GetField:CloseEventField}
end function

sub Main()
    m.failures = 0
    m.top = {focusCount:0, SetFocus:FocusHome}
    m.submitted = []
    retired = {id:"retired", close:false, isSameNode:DialogMatches, UnobserveField:ClearWatch, removed:[]}
    active = {id:"active", text:"current", close:false, isSameNode:DialogMatches, UnobserveField:ClearWatch, removed:[]}
    m.searchDlg = active
    m.searchText = "current"
    m.searchCancel = false
    OnSearchText(MakeEvent(retired, "stale"))
    check_value("Retired text does not mutate active query", "current", m.searchText)
    OnSearchButton(MakeEvent(retired, 1))
    check_value("Retired button neither cancels nor closes active dialog", false, m.searchCancel or active.close)
    ' Sin cancelación, el cierre retirado también podría enviar la consulta.
    m.searchCancel = false
    OnSearchClosed(MakeEvent(retired, true))
    check_value("Retired closure does not submit or focus", 0, m.submitted.Count() + m.top.focusCount)
    check_value("Retired closure preserves active owner", true, m.searchDlg <> invalid)

    m.searchDlg = active
    m.searchText = "current"
    m.searchCancel = false
    m.submitted = []
    m.top.focusCount = 0
    active.text = "updated"
    OnSearchText(MakeEvent(active, "updated"))
    OnSearchClosed(MakeEvent(active, true))
    OnSearchClosed(MakeEvent(active, true))
    check_value("Active closure restores focus once", 1, m.top.focusCount)
    check_value("Active closure submits latest query once", 1, m.submitted.Count())
    check_value("Active closure removed all observers", 3, active.removed.Count())

    m.searchDlg = active
    m.searchCancel = false
    OnSearchButton(MakeEvent(active, 1))
    OnSearchClosed(MakeEvent(active, true))
    check_value("Active cancellation restores focus without search", 1, m.submitted.Count())
    if IncludeSearchSnapshotCases()
        m.searchDlg = active
        active.text = "final query"
        m.searchText = "old query"
        m.searchCancel = false
        OnSearchClosed(MakeEvent(active, true))
        check_value("Closure submits current dialog text without waiting for queued text", "final query", m.submitted.Peek())

        m.searchDlg = active
        active.text = ""
        m.searchText = ""
        OnSearchClosed(MakeEvent(active, true))
        check_value("Intentionally cleared query is not submitted", 2, m.submitted.Count())
    end if
    if IncludeCatalogCancelCase() then CheckCatalogCancel(active)
    if IncludeSearchButtonIndex() then CheckSearchButtonIndex(active)
    if IncludeSearchDialogSetup() then CheckSearchDialogSetup()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckCatalogCancel(dialog as Object)
    m.NAV = [{id:"vod"}, {id:"search"}]
    m.navIdx = 0 : m.navCursor = 1
    m.searchTargetIdx = 1
    m.searchDlg = dialog
    m.searchCancel = false
    dialog.text = "do not submit"
    m.itemTask = {control:"RUN",UnobserveField:ClearWatch,removed:[]}
    m.catTask = {control:"RUN"}
    m.rawItems = [{contentId:"retained"}]
    m.gridIdx = 0 : m.rowOffset = 2
    m.vodFailedPage = 2
    m.top.focusCount = 0
    m.submitted = []
    OnSearchButton(MakeEvent(dialog, 1))
    OnSearchClosed(MakeEvent(dialog, true))
    check_value("Cancel releases the dialog without entering the search route", true, m.searchDlg = invalid and m.searchTargetIdx = invalid and m.navIdx = 0 and m.submitted.Count() = 0)
    check_value("Cancel leaves the current catalog requests and retry untouched", true, m.itemTask.control = "RUN" and m.catTask.control = "RUN" and m.vodFailedPage = 2)
    OnSearchClosed(MakeEvent(dialog, true))
    check_value("Duplicate close does not steal focus or change retained rows", true, m.top.focusCount = 1 and m.rawItems[0].contentId = "retained" and m.gridIdx = 0 and m.rowOffset = 2)
end sub

sub CheckSearchButtonIndex(dialog as Object)
    m.searchDlg = dialog
    m.searchCancel = false
    m.searchTargetIdx = invalid
    m.submitted = []
    dialog.text = "new query"
    for each index in [-1, 2]
        dialog.close = false
        OnSearchButton(MakeEvent(dialog, index))
        check_value("Unmapped button index cannot close search: " + index.ToStr(), true, not dialog.close and not m.searchCancel and m.searchDlg <> invalid)
    end for
    OnSearchButton(MakeEvent(dialog, 0))
    OnSearchClosed(MakeEvent(dialog, true))
    check_value("The Search button still submits the current term on close", true, m.submitted.Count() = 1 and m.submitted[0] = "new query")
end sub

function FixtureSearchScene() as Object
    return m.scene
end function

function ObserveSearchDialogField(field as String, callback as String) as Boolean
    return m.deniedField <> field
end function

function CreateFixtureSearchDialog() as Object
    return m.newDialog
end function

sub ShowUiNotice(message as String)
    m.notice = message
end sub

sub CheckSearchDialogSetup()
    m.top.GetScene = FixtureSearchScene
    m.NAV = [{id:"vod"}, {id:"search"}]
    for each deniedField in ["buttonSelected", "wasClosed"]
        ResetSearchSetup(deniedField)
        ShowSearchDialog()
        check_value("A rejected " + deniedField + " observer cannot publish the modal", true, m.top.scene.dialog = invalid and m.searchDlg = invalid)
        check_value("A rejected " + deniedField + " observer releases setup and keeps the catalog", true, m.top.focusCount = 1 and m.searchTargetIdx = invalid and m.itemTask.control = "RUN" and m.vodFailedPage = 2 and m.navIdx = 0 and m.newDialog.removed.Count() = 3)
        OnSearchClosed(MakeEvent(m.newDialog, true))
        check_value("A late close cannot submit or steal focus: " + deniedField, true, m.submitted.Count() = 0 and m.top.focusCount = 1 and m.navIdx = 0 and m.itemTask.control = "RUN")
    end for
    ResetSearchSetup("text")
    ShowSearchDialog()
    check_value("Missing optional text watch does not prevent a usable modal", true, m.top.scene.dialog.IsSameNode(m.newDialog) and m.searchDlg.IsSameNode(m.newDialog))
    OnSearchClosed(MakeEvent(m.newDialog, true))
    check_value("Close still reads the query from the dialog snapshot", true, m.submitted.Count() = 1 and m.submitted[0] = "synthetic query" and m.top.focusCount = 1)
end sub

sub ResetSearchSetup(deniedField as String)
    m.navIdx = 0
    m.searchTargetIdx = 1
    m.lastSearch = "synthetic query"
    m.searchDlg = invalid
    m.top.scene = {}
    m.top.focusCount = 0
    m.itemTask = {control:"RUN",UnobserveField:ClearWatch,removed:[]}
    m.catTask = {control:"RUN"}
    m.vodFailedPage = 2
    m.submitted = []
    m.newDialog = {id:"candidate", deniedField:deniedField, IsSameNode:DialogMatches, ObserveField:ObserveSearchDialogField, UnobserveField:ClearWatch, removed:[]}
end sub

function IsLiveSection(section as String) as Boolean
    return false
end function

function CloseEventField() as String
    return "wasClosed"
end function
