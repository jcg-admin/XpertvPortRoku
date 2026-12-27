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
    return {sender:sender, value:value, GetRoSGNode:EventNode, GetData:EventValue}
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
    print "FAILURES="; m.failures.ToStr()
end sub
