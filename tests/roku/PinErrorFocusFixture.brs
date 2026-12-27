function IsSameNode(other)
    return m.id = other.id
end function
sub UnobserveField(field)
    m.unobserved = m.unobserved + 1
end sub
function Source()
    return m.node
end function
function DialogFor(id)
    return {id:id, unobserved:0, close:false, IsSameNode:IsSameNode, UnobserveField:UnobserveField}
end function
function CloseEvent(node)
    return {node:node, GetRoSGNode:Source}
end function
sub PinCancel()
    m.focusRestores = m.focusRestores + 1
end sub
sub FocusPinPad(active as Boolean)
    if active then m.focusCount = m.focusCount + 1
end sub
sub TestPinResetFocus()
    oldTimer = DialogFor("old")
    currentTimer = DialogFor("current")
    dlg = DialogFor("dialog")
    dlg.message = "original"
    dlg.pinPad = {focusCount:0, SetFocus:FocusPinPad}
    m.pinDlg = dlg
    m.pinResetDlg = dlg
    m.pinResetTimer = currentTimer
    m.pinResetMessage = "latest reset"
    OnPinResetFire(CloseEvent(oldTimer))
    check_value("retired timer preserves current timer", true, m.pinResetTimer <> invalid)
    check_value("retired timer preserves queued dialog", true, m.pinResetDlg <> invalid)
    check_value("retired timer does not change current message", "original", dlg.message)
    check_value("retired timer cannot steal focus", 0, dlg.pinPad.focusCount)
    OnPinResetFire(CloseEvent(currentTimer))
    check_value("current timer applies latest message", "latest reset", dlg.message)
    check_value("current timer restores focus once", 1, dlg.pinPad.focusCount)
    check_value("current timer clears queued ownership", true, m.pinResetTimer = invalid and m.pinResetDlg = invalid)
    OnPinResetFire(CloseEvent(currentTimer))
    check_value("duplicate event cannot remove observer twice", 1, currentTimer.unobserved)
end sub
sub Main()
    m.failures = 0
    if m.runPinReset = true
        TestPinResetFocus()
        print "FAILURES=";m.failures
        return
    end if
    m.focusRestores = 0
    active = DialogFor("new")
    old = DialogFor("old")
    m.pinErrorDlg = active
    OnErrorDlgClosed(CloseEvent(old))
    check_value("retired error cannot restore focus", 0, m.focusRestores)
    check_value("retired error cannot close its old view", false, old.close)
    OnErrorDlgClosed(CloseEvent(invalid))
    check_value("missing event source cannot restore focus", 0, m.focusRestores)
    m.focusRestores = 0
    OnErrorDlgClosed(CloseEvent(active))
    check_value("current error restores focus once", 1, m.focusRestores)
    check_value("current dialog releases both observers", 2, active.unobserved)
    OnErrorDlgClosed(CloseEvent(active))
    check_value("duplicate event cannot steal focus", 1, m.focusRestores)
    print "FAILURES=";m.failures
end sub
