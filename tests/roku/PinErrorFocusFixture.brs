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
sub Main()
    m.failures = 0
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
