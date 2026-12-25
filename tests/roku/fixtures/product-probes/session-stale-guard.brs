function Data() as Boolean
    return m.signal
end function
sub CheckOtaKit(force as Boolean)
    ' Espía sin acceso a red, sin invocar el flujo OTA.
    m.otaIntent = m.otaIntent + 1
end sub
function v4a26() as Boolean
    m.validityReads = m.validityReads + 1
    return m.syntheticLocalValid
end function
sub RegisterAccount()
    ' Sólo cuenta la decisión y marca trabajo en vuelo.
    m.requests = m.requests + 1
    m.renewing = true
end sub
sub Main()
    m.failures = 0
    m.top = {sessionStale:true}
    m.renewing = true
    m.syntheticLocalValid = true
    m.validityReads = 0
    m.requests = 0
    m.otaIntent = 0
    OnSessionStale({GetData:Data,signal:false})
    check_value("False signal does not consume marker",true,m.top.sessionStale)
    check_value("False signal has no emitted check intent",0,m.otaIntent)
    OnSessionStale({GetData:Data,signal:true})
    check_value("In-flight stale signal is consumed",false,m.top.sessionStale)
    check_value("In-flight guard does not reread local validity",0,m.validityReads)
    check_value("In-flight guard does not start duplicate registration",0,m.requests)
    m.renewing = false
    m.syntheticLocalValid = false
    m.top.sessionStale = true
    OnSessionStale({GetData:Data,signal:true})
    check_value("Idle guard reads invalid local state",1,m.validityReads)
    check_value("Invalid local state does not start renewal through stale signal",0,m.requests)
    m.syntheticLocalValid = true
    m.top.sessionStale = true
    OnSessionStale({GetData:Data,signal:true})
    check_value("Valid local state starts one renewal",1,m.requests)
    m.top.sessionStale = true
    OnSessionStale({GetData:Data,signal:true})
    check_value("Second stale signal after starting stays single-flight",1,m.requests)
    check_value("Check intent is upstream of the guard; never executed by spy",4,m.otaIntent)
    print "FAILURES="; m.failures
end sub
