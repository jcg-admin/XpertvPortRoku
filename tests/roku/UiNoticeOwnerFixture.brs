function TimerOwner() as Dynamic
    return m.owner
end function
function IsSameTimer(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub ObserveTimer(field as String, callback as String)
    m.callback = callback
end sub
function NewNoticeTimer() as Object
    m.timerCount += 1
    return {identifier:m.timerCount, IsSameNode:IsSameTimer, ObserveField:ObserveTimer}
end function
function TimerFire(owner as Dynamic) as Object
    return {owner:owner, GetRoSGNode:TimerOwner}
end function
sub RenderHeader()
    m.headerRenders += 1
end sub
sub Main()
    m.failures = 0
    m.timerCount = 0
    m.headerRenders = 0
    m.uiNoticeTimer = invalid
    ShowUiNotice("First filter")
    retired = m.uiNoticeTimer
    ShowUiNotice("Current filter")
    current = m.uiNoticeTimer
    check_value("Replacement arms its own timer and stops the old one", true, retired.control = "stop" and current.control = "start" and current.callback = "OnUiNoticeHide")
    OnUiNoticeHide(TimerFire(retired))
    OnUiNoticeHide(TimerFire(invalid))
    check_value("Retired or missing timer cannot clear the current notice", true, m.uiNotice = "Current filter" and m.uiNoticeTimer.IsSameNode(current) and m.headerRenders = 2)
    OnUiNoticeHide(TimerFire(current))
    check_value("Current expiry clears its notice and retires its timer", true, m.uiNotice = "" and m.uiNoticeTimer = invalid and m.headerRenders = 3)
    OnUiNoticeHide(TimerFire(current))
    check_value("Duplicate expiry does not render again", 3, m.headerRenders)
    print "FAILURES="; m.failures.ToStr()
end sub
