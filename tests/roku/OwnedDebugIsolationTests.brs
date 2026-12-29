function ShowSignal() as Boolean
    return true
end function

sub ShowOverlayFromHome(home as Object, overlay as Dynamic)
    m.overlayCalls = m.overlayCalls + 1
end sub

sub Main()
    m.failures = 0
    event = {GetData: ShowSignal}
    m.top = {showDebug: true}
    m.homeScreen = {visible:true}
    m.debugScreen = invalid
    m.overlayCalls = 0
    OnShowDebug(event)
    check_value("Absent diagnostic view does not intercept navigation", 0, m.overlayCalls)
    check_value("Absent diagnostic view clears the delegated request", false, m.top.showDebug)
    m.previousCalls = m.overlayCalls
    m.debugScreen = {visible:false}
    m.top.showDebug = true
    OnShowDebug(event)
    check_value("Present diagnostic view retains navigation", 1, m.overlayCalls - m.previousCalls)
    print "FAILURES="; m.failures.ToStr()
end sub
