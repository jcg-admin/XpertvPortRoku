sub FixtureUnobserve(field as String)
end sub

function SameTimer(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
function RetryTimer(id as Integer) as Object
    return {fixtureId:id, IsSameNode:SameTimer, UnobserveField:FixtureUnobserve, control:"start"}
end function
function EventSource() as Object
    return m.timer
end function
function v4a26() as Boolean
    return m.hasValidContext
end function
sub RegisterAccount()
    m.started = m.started + 1
    m.renewing = true
end sub
sub Main()
    m.failures = 0
    m.started = 0
    m.hasValidContext = false
    m.renewing = false
    m.setupScreen = {status:"unchanged"}
    m.retryTimer = RetryTimer(1)
    owner = {timer:m.retryTimer, GetRoSGNode:EventSource}
    other = {timer:RetryTimer(2), GetRoSGNode:EventSource}
    OnRetryTick(other)
    check_value("Foreign timer cannot start or change status", "0:unchanged", m.started.ToStr()+":"+m.setupScreen.status)
    m.started = 0
    m.renewing = true
    OnRetryTick(owner)
    check_value("Timer cannot supersede registration in flight", 0, m.started)
    m.started = 0
    m.renewing = false
    OnRetryTick(owner)
    check_value("Current timer starts one registration", 1, m.started)
    OnRetryTick(owner)
    check_value("Duplicate timer cannot start another registration", 1, m.started)
    print "FAILURES=";m.failures
end sub
