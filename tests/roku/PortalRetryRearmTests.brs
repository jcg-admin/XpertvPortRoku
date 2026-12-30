function FixtureObserve(field as String, callback as String) as Boolean
    if m.rejectObserver = true then return false
    m.observer = callback
    return true
end function
sub FixtureUnobserve(field as String)
    m.observer = ""
end sub
function SameTimer(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
function FixtureNewTimer() as Object
    if m.rejectTimer = true then return invalid
    m.lastId = m.lastId + 1
    timer = {fixtureId:m.lastId, IsSameNode:SameTimer, ObserveField:FixtureObserve, UnobserveField:FixtureUnobserve, rejectObserver:m.rejectObserver}
    m.latestTimer = timer
    return timer
end function
function EventSource() as Object
    return m.timer
end function
function v4a26() as Boolean
    return m.hasContext
end function
sub CheckOtaKit(forceRenew as Boolean)
end sub
sub RegisterAccount()
    m.started = m.started + 1
end sub
sub Main()
    m.failures = 0
    m.started = 0
    m.lastId = 0
    m.hasContext = false
    m.setupScreen = {}
    RenewFailed("fixture")
    old = m.retryTimer
    check_value("Backoff starts at five seconds", 5, old.duration)
    RenewFailed("fixture")
    current = m.retryTimer
    check_value("Replacement doubles the backoff", 10, current.duration)
    check_value("Previous schedule is stopped and has a distinct owner", true, old.control = "stop" and old.fixtureId <> current.fixtureId)
    OnRetryTick({timer:old, GetRoSGNode:EventSource})
    check_value("Queued old fire cannot launch early", 0, m.started)
    m.started = 0
    m.retryTimer = current
    OnRetryTick({timer:current, GetRoSGNode:EventSource})
    check_value("Current schedule starts one registration", 1, m.started)
    if m.checkDuplicates
        OnRetryTick({timer:current, GetRoSGNode:EventSource})
        check_value("Duplicate fire does not start a second registration", 1, m.started)
        RenewFailed("fixture")
        successor = m.retryTimer
        OnRetryTick({timer:current, GetRoSGNode:EventSource})
        check_value("Late duplicate cannot consume the successor schedule", true, m.started = 1 and m.retryTimer.IsSameNode(successor))
    end if
    for each delay in [20,40,60,60]
        RenewFailed("fixture")
    end for
    check_value("Backoff remains capped at sixty seconds", 60, m.retryTimer.duration)
    check_value("Retry cap retains non-repeating timer", false, m.retryTimer.repeat)
    if m.checkFireCleanup
        fired = m.retryTimer
        m.hasContext = true
        OnRetryTick({timer:fired, GetRoSGNode:EventSource})
        check_value("Consumed fire detaches even when cached context suppresses registration", true, m.retryTimer = invalid and fired.observer = "" and m.started = 1)
    end if
    if m.checkRegistration
        prior = m.retryTimer
        m.rejectObserver = true
        RenewFailed("fixture")
        check_value("Rejected observer leaves no current or running timer", true, m.retryTimer = invalid and prior.control = "stop" and m.latestTimer.control <> "start")
        check_value("Rejected observer does not promise scheduled retry", true, Instr(1, m.setupScreen.status, "Reintentando en") = 0 and m.renewing = false)
        OnRetryTick({timer:prior, GetRoSGNode:EventSource})
        check_value("Retired owner cannot restart after failed registration", 1, m.started)
        if m.checkAllocation
            m.rejectTimer = true
            RenewFailed("fixture")
            check_value("Missing timer leaves no owner or announced retry", true, m.retryTimer = invalid and Instr(1, m.setupScreen.status, "Reintentando en") = 0)
        end if
    end if
    if m.checkBusy
        for each allocationFailure in [false, true]
            m.rejectTimer = allocationFailure
            m.rejectObserver = not allocationFailure
            m.setupScreen.busy = true
            RenewFailed("fixture")
            check_value("Setup clears activity when no retry can be scheduled", true, m.retryTimer = invalid and m.setupScreen.busy = false)
        end for
    end if
    if m.checkAccess
        previous = m.retryTimer
        codes = ["portal_config_unavailable", "portal_activation_unavailable", "http_401", "http_403"]
        if m.checkSessionStorage then codes.Push("portal_session_storage_unavailable")
        for each code in codes
            m.setupScreen.busy = true
            RenewFailed(code)
            check_value("Non-transient access failure clears timer and busy: " + code, true, m.retryTimer = invalid and m.setupScreen.busy = false and Instr(1, m.setupScreen.status, "Reintentando en") = 0)
        end for
        OnRetryTick({timer:previous, GetRoSGNode:EventSource})
        check_value("Retired retry cannot restart denied access", 1, m.started)
        RenewFailed("transport_error")
        check_value("Transport failure remains recoverable", true, m.retryTimer <> invalid and Instr(1, m.setupScreen.status, "Reintentando en") > 0)
    end if
    print "FAILURES=";m.failures
end sub
