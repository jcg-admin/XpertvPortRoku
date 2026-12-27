function SameWarning(other as Object) as Boolean
    return m.id = other.id
end function
sub IgnoreObserver(field as String)
end sub
function MakeWarning(id as String) as Object
    return {id:id, IsSameNode:SameWarning, UnobserveField:IgnoreObserver, close:false}
end function
function WarningNode() as Object
    return m.node
end function
function WarningChoice() as Integer
    return m.choice
end function
function WarningEvent(dlg as Object, choice as Integer) as Object
    return {node:dlg, choice:choice, GetRoSGNode:WarningNode, GetData:WarningChoice}
end function
sub RecordFocus(value as Boolean)
    m.focused = value
end sub
function VodCodecKey(item as Object) as String
    return item.key
end function
sub DoOpenItem(idx as Integer)
    m.opens += 1
end sub
sub OpenItem(idx as Integer)
    m.opens += 1
    m.checked = m.codecWarningAcceptedKey
end sub
sub ResetWarning(key as String, nav as Integer)
    m.opens = 0
    m.checked = ""
    m.items = [{key:key}]
    m.navIdx = nav
    m.codecWarningAcceptedKey = ""
    m.codecPendingKey = "title|one"
    m.codecPendingIdx = 0
    m.codecPendingSection = 0
    m.codecWarningDlg = MakeWarning("current")
    m.top = {SetFocus:RecordFocus, focused:false}
end sub
sub Main()
    m.failures = 0
    ResetWarning("title|two", 0)
    OnCodecWarningButton(WarningEvent(m.codecWarningDlg, 0))
    check_value("Different version at prior index is not opened", 0, m.opens)
    check_value("Stale selection restores focus", true, m.top.focused)
    ResetWarning("title|one", 1)
    OnCodecWarningButton(WarningEvent(m.codecWarningDlg, 0))
    check_value("Same identity in a different section is not opened", 0, m.opens)
    ResetWarning("title|one", 0)
    current = m.codecWarningDlg
    OnCodecWarningButton(WarningEvent(current, 0))
    OnCodecWarningButton(WarningEvent(current, 0))
    check_value("Current choice goes through the normal entry once", "title|one", m.checked)
    check_value("Confirmation does not persist", "", m.codecWarningAcceptedKey)
    check_value("Duplicate confirmation starts once", 1, m.opens)
    ResetWarning("title|one", 0)
    OnCodecWarningClosed(WarningEvent(m.codecWarningDlg, 1))
    check_value("Dismissal keeps playback stopped", 0, m.opens)
    check_value("Dismissal returns focus", true, m.top.focused)
    print "FAILURES="; m.failures
end sub
