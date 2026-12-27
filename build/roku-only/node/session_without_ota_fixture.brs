function EventValue() as Boolean
    return m.value
end function
sub CheckOtaKit(forceRenew as Boolean)
    m.updateCalls = m.updateCalls + 1
end sub
function v4a26() as Boolean
    return m.syntheticSession
end function
sub RegisterAccount()
    m.renewCalls = m.renewCalls + 1
end sub
sub Main()
    m.failures = 0
    m.top = {sessionStale:true}
    m.updateCalls = 0
    m.renewCalls = 0
    m.syntheticSession = true
    m.renewing = false
    active = {value:true,GetData:EventValue}
    OnSessionStale(active)
    check_value("Session renewal does not trigger an OTA task", 0, m.updateCalls)
    check_value("Existing session still requests one automatic renewal", 1, m.renewCalls)
    check_value("Stale session notice is acknowledged", false, m.top.sessionStale)
    m.renewing = true
    OnSessionStale(active)
    check_value("Renewal already in progress does not restart", 1, m.renewCalls)
    print "FAILURES="; m.failures.ToStr()
end sub
