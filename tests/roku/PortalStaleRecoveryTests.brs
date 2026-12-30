function v4a25() as Object
    return {}
end function
sub FixtureRetirePlayback(name as String)
end sub
function FixtureEventData() as Dynamic
    return m.payload
end function

function FixtureEventNode() as Object
    return m.owner
end function

function FixtureSameNode(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function

function FixtureObserve(field as String, callback as String) as Boolean
    return true
end function

sub FixtureUnobserve(field as String)
end sub

function FixtureNewTimer() as Object
    m.timerId = m.timerId + 1
    return {fixtureId:m.timerId, IsSameNode:FixtureSameNode, ObserveField:FixtureObserve, UnobserveField:FixtureUnobserve}
end function

function v4a26() as Boolean
    return m.hasLocalContext
end function

function v4a27() as Object
    return {drmId:"local", reserve1:"local"}
end function

function v4a21_activeKv() as String
    return "test"
end function

function v4a23(session as Object) as Boolean
    m.savedUser = session.userId
    return true
end function

function Api_ParseOp(payload as Object) as Object
    return payload
end function

function IsValidStr(value as Dynamic) as Boolean
    return value <> invalid and value <> ""
end function

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

sub RegisterAccount()
    m.started = m.started + 1
    m.renewing = true
end sub

sub ShowHome()
end sub

sub TryEnterHome()
end sub

sub Main()
    m.failures = 0
    m.timerId = 0
    m.started = 0
    m.hasLocalContext = true
    m.top = {sessionStale:true}
    m.setupScreen = {}
    m.homeScreen = {CallFunc:FixtureRetirePlayback}
    m.enteredHome = true

    RenewFailed("timeout_11s")
    check_value("Existing context alone does not start a retry", true, m.retryTimer = invalid)

    OnSessionStale({payload:true, GetData:FixtureEventData})
    check_value("Stale signal starts one renewal", 1, m.started)
    m.regTask = FixtureNewTimer()
    failed = {owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"timeout_11s", GetData:FixtureEventData}
    OnRenewError(failed)
    owner = m.retryTimer
    check_value("Failed renewal retains a retry owner despite cached context", true, owner <> invalid)
    foreign = FixtureNewTimer()
    OnRetryTick({owner:foreign, GetRoSGNode:FixtureEventNode})
    check_value("Foreign timer leaves registration count unchanged", 1, m.started)
    OnSessionStale({payload:true, GetData:FixtureEventData})
    sameOwner = false
    if owner <> invalid and m.retryTimer <> invalid
        sameOwner = m.retryTimer.IsSameNode(owner)
    end if
    check_value("Another stale signal waits for the existing backoff owner", true, m.started = 1 and sameOwner)
    if owner <> invalid
        event = {owner:owner, GetRoSGNode:FixtureEventNode}
        OnRetryTick(event)
        OnRetryTick(event)
    end if
    check_value("Owned timeout retries exactly once despite cached context", 2, m.started)

    m.actTask = FixtureNewTimer()
    m.renewing = true
    active = {owner:m.actTask, GetRoSGNode:FixtureEventNode, payload:{userId:"local-user", portalCode:"test"}, GetData:FixtureEventData}
    m.newSn = "local"
    m.newSnToken = "synthetic"
    OnRenewActive(active)
    check_value("Successful activation stores new user and ends renewal", true, m.savedUser = "local-user" and m.renewing = false)
    RenewFailed("timeout_11s")
    check_value("Successful activation clears forced retry mode", true, m.retryTimer = invalid)
    if m.checkHttpRearm = true then CheckHttpRenewalRearm()
    if m.checkBlankUser = true then CheckBlankUserRenewal()
    if m.checkTerminalDenial = true then CheckTerminalDenial()
    if m.checkBackoffCycle = true then CheckBackoffCycle()
    print "FAILURES=";m.failures
end sub

sub CheckHttpRenewalRearm()
    OnSessionStale({payload:true, GetData:FixtureEventData})
    retired = FixtureNewTimer()
    m.actTask = retired
    OnRenewError({owner:retired, GetRoSGNode:FixtureEventNode, payload:"http_204", GetData:FixtureEventData})
    owner = m.retryTimer
    check_value("Owned HTTP 204 keeps cached user and schedules renewal", true, owner <> invalid and m.savedUser = "local-user")
    if owner <> invalid then OnRetryTick({owner:owner, GetRoSGNode:FixtureEventNode})
    current = FixtureNewTimer()
    m.regTask = current
    OnRenewActive({owner:retired, GetRoSGNode:FixtureEventNode, payload:{userId:"obsolete"}, GetData:FixtureEventData})
    OnRenewError({owner:retired, GetRoSGNode:FixtureEventNode, payload:"http_204", GetData:FixtureEventData})
    check_value("Retired activation callbacks cannot supersede registration", true, m.started = 4 and m.savedUser = "local-user" and m.renewing = true and m.retryTimer = invalid and m.regTask.IsSameNode(current))
    m.regTask = invalid
    m.actTask = FixtureNewTimer()
    OnRenewActive({owner:m.actTask, GetRoSGNode:FixtureEventNode, payload:{portalCodeList:[{portalCode:"test"}]}, GetData:FixtureEventData})
    check_value("Partial activation cannot replace user and rearms renewal", true, m.savedUser = "local-user" and m.retryTimer <> invalid and m.renewing = false)
end sub

sub CheckBlankUserRenewal()
    retry = m.retryTimer
    OnRetryTick({owner:retry, GetRoSGNode:FixtureEventNode})
    m.actTask = FixtureNewTimer()
    OnRenewActive({owner:m.actTask, GetRoSGNode:FixtureEventNode, payload:{userId:"   "}, GetData:FixtureEventData})
    check_value("Blank activation user preserves the session and rearms renewal", true, m.savedUser = "local-user" and m.retryTimer <> invalid and not m.renewing)
end sub

sub CheckTerminalDenial()
    if m.retryTimer <> invalid then OnRetryTick({owner:m.retryTimer, GetRoSGNode:FixtureEventNode})
    denied = FixtureNewTimer()
    m.actTask = denied
    m.regTask = invalid
    OnRenewError({owner:denied, GetRoSGNode:FixtureEventNode, payload:"http_403", GetData:FixtureEventData})
    check_value("Owned terminal refusal does not schedule another attempt", true, m.retryTimer = invalid and m.renewing = false and m.savedUser = "local-user")
    started = m.started
    OnSessionStale({payload:true, GetData:FixtureEventData})
    check_value("Further stale signals cannot bypass terminal refusal", true, m.started = started and not m.renewing and m.retryTimer = invalid)
    OnSessionStale({payload:true, GetData:FixtureEventData})
    check_value("Denial remains terminal when another catalog operation reports stale", true, m.started = started)
end sub

sub CheckBackoffCycle()
    ' Otra pérdida de sesión tras activar exitosamente parte de un plazo nuevo.
    m.retryDelay = 0
    OnSessionStale({payload:true, GetData:FixtureEventData})
    for each delay in [5,10,20,40,60,60]
        m.regTask = FixtureNewTimer()
        failed = {owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData}
        OnRenewError(failed)
        check_value("Owned transient failure delay " + delay.ToStr(), delay, m.retryTimer.duration)
        timer = m.retryTimer
        OnRetryTick({owner:timer, GetRoSGNode:FixtureEventNode})
    end for
    current = FixtureNewTimer()
    m.actTask = current
    stale = FixtureNewTimer()
    OnRenewActive({owner:stale, GetRoSGNode:FixtureEventNode, payload:{userId:"ignored",portalCode:"test"}, GetData:FixtureEventData})
    check_value("Retired activation cannot reset a capped active renewal", true, m.retryDelay = 60 and m.actTask.IsSameNode(current) and m.renewing)
    OnRenewActive({owner:current, GetRoSGNode:FixtureEventNode, payload:{userId:"local-user",portalCode:"test"}, GetData:FixtureEventData})
    check_value("Owned successful activation clears renewal and timer", true, not m.renewing and m.retryTimer = invalid and not m.portalRenewalRequired)
    check_value("Successful renewal clears previous outage delay", 0, m.retryDelay)
    OnSessionStale({payload:true, GetData:FixtureEventData})
    m.regTask = FixtureNewTimer()
    OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
    check_value("Independent outage restarts at five seconds", 5, m.retryTimer.duration)
    timer = m.retryTimer
    OnRetryTick({owner:timer, GetRoSGNode:FixtureEventNode})
    m.actTask = FixtureNewTimer()
    OnRenewError({owner:m.actTask, GetRoSGNode:FixtureEventNode, payload:"http_403", GetData:FixtureEventData})
    check_value("Access denial stops current retry without replacing user", true, m.retryTimer = invalid and not m.renewing and m.savedUser = "local-user")
    started = m.started
    OnSessionStale({payload:true, GetData:FixtureEventData})
    check_value("Repeated stale signal remains blocked after denial", started, m.started)
end sub
