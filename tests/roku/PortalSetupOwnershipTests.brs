function v4a25() as Object
    return {}
end function
sub FixtureRetirePlayback(name as String)
end sub
function FixtureEventNode() as Object
    return m.owner
end function

function FixtureEventData() as String
    if m.payload <> invalid then return m.payload
    return "timeout_11s"
end function

function FixtureSameNode(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function

function FixtureObserve(field as String, callback as String) as Boolean
    if field = m.rejectField then return false
    m.observers[field] = callback
    return true
end function

sub FixtureUnobserve(field as String)
    m.observers.Delete(field)
end sub

sub FixtureSetFocus(active as Boolean)
end sub

function FixtureNode(control as String, fields as Object) as Object
    m.nodeId = m.nodeId + 1
    return {fixtureId:m.nodeId, control:control, observers:fields, IsSameNode:FixtureSameNode, ObserveField:FixtureObserve, UnobserveField:FixtureUnobserve}
end function

function FixtureNewTimer() as Object
    if m.rejectTimer = true then return invalid
    return FixtureNode("", {})
end function

function v4a26() as Boolean
    return false
end function

function v4a27() as Object
    return {}
end function

function v4a34() as Object
    return {}
end function

function SafeStr(value as Dynamic) as String
    return value
end function

function Api_ParseOp(payload as String) as Object
    m.parses = m.parses + 1
    if payload = "blank-token" then return {snToken:"   ", sn:"fixture"}
    if payload = "array-body" then return ["invalid"]
    if payload = "blank-serial" then return {snToken:"synthetic-token", sn:"   "}
    if payload = "missing-serial" then return {snToken:"synthetic-token"}
    return {snToken:payload, sn:"fixture"}
end function

function IsValidStr(value as Dynamic) as Boolean
    return value <> invalid and value <> ""
end function

function v4a21() as Object
    return {snSecret:"fixture-secret"}
end function

function v4a16(value as String) as String
    return value
end function

function Api_OpTask(operation as String, args as Object) as Dynamic
    m.lastOperation = operation
    if operation = "active" and m.trackedRegistration <> invalid then m.observersAtHandoff = m.trackedRegistration.observers.Count()
    m.allocationWithOldOwner = m.regTask <> invalid or m.actTask <> invalid or m.retryTimer <> invalid
    return m.nextTask
end function

sub ResetSetup()
    m.rejectTimer = false
    m.regTask = invalid
    m.actTask = invalid
    m.retryTimer = invalid
    m.nextTask = invalid
    m.trackedRegistration = invalid
    m.setupScreen = {SetFocus:FixtureSetFocus}
    m.homeScreen = {CallFunc:FixtureRetirePlayback}
end sub

sub Main()
    m.failures = 0
    m.nodeId = 0
    ResetSetup()
    old = FixtureNode("RUN", {rawResp:"OnRenewActive", error:"OnRenewError"})
    successor = FixtureNode("", {})
    m.actTask = old
    m.nextTask = successor
    ShowSetup()
    check_value("Setup stops superseded activation", "STOP", old.control)
    check_value("Setup detaches activation before allocating its successor", false, m.allocationWithOldOwner)
    check_value("Superseded activation has no observers", 0, old.observers.Count())
    OnRenewError({owner:old, GetRoSGNode:FixtureEventNode, GetData:FixtureEventData})
    check_value("Delayed old error cannot affect the new registration", true, m.renewing and m.regTask.IsSameNode(successor) and successor.control = "RUN")

    ResetSetup()
    old = FixtureNode("RUN", {rawResp:"OnRenewSnToken", error:"OnRenewError"})
    m.regTask = old
    ShowSetup()
    check_value("Unavailable replacement still stops and detaches old registration", true, old.control = "STOP" and m.regTask = invalid and old.observers.Count() = 0)
    check_value("Unavailable task is diagnosed without scheduling", true, m.retryTimer = invalid and Instr(1, m.setupScreen.status, "PORTAL-002") > 0)

    ResetSetup()
    old = FixtureNode("start", {fire:"OnRetryTick"})
    m.retryTimer = old
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    check_value("Setup retires retry timer before allocating registration", true, old.control = "stop" and old.observers.Count() = 0 and not m.allocationWithOldOwner)
    OnRetryTick({owner:old, GetRoSGNode:FixtureEventNode})
    check_value("Queued old timer does not prevent running registration", true, m.renewing and m.regTask.IsSameNode(m.nextTask))
    if m.checkLateSuccess = true
        CheckLateRegistrationSuccess()
        CheckSetupBackoffReset()
        CheckSetupFailureDiagnosis()
    end if
    if m.checkFailedObservers = true then CheckFailedObservers()
    if m.checkHandoffObservers = true then CheckHandoffObservers()
    if m.checkEnvelopeDiagnosis = true then CheckEnvelopeDiagnosis()
    if m.checkConflictDiagnosis = true then CheckConflictDiagnosis()
    if m.checkPrivateError = true then CheckPrivateError()
    if m.checkRegistration then CheckTaskObserverRegistration()
    if m.checkDecodedRegistration then CheckDecodedRegistration()
    if m.checkSetupKeys then CheckSetupKeys()
    print "FAILURES=";m.failures
end sub

sub CheckLateRegistrationSuccess()
    ResetSetup()
    m.parses = 0
    old = FixtureNode("RUN", {rawResp:"OnRenewSnToken", error:"OnRenewError"})
    m.regTask = old
    current = FixtureNode("", {})
    m.nextTask = current
    ShowSetup()
    OnRenewSnToken({owner:old, GetRoSGNode:FixtureEventNode, payload:"retired-token", GetData:FixtureEventData})
    check_value("Late successful registration is ignored before parsing", true, m.parses = 0 and m.actTask = invalid and m.regTask.IsSameNode(current))
    activation = FixtureNode("", {})
    m.nextTask = activation
    OnRenewSnToken({owner:current, GetRoSGNode:FixtureEventNode, payload:"current-token", GetData:FixtureEventData})
    check_value("Only replacement registration starts activation", true, m.parses = 1 and m.newSnToken = "current-token" and m.lastOperation = "active" and m.regTask = invalid and m.actTask.IsSameNode(activation) and activation.control = "RUN")
end sub

sub CheckSetupBackoffReset()
    ResetSetup()
    m.portalRenewalRequired = false
    m.retryDelay = 60
    RenewFailed("timeout_11s")
    retiring = m.retryTimer
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
    replacement = m.retryTimer
    check_value("Setup restart abandons old backoff and starts at five seconds", true, retiring.duration = 60 and retiring.control = "stop" and replacement.duration = 5 and not replacement.IsSameNode(retiring))
    m.nextTask = FixtureNode("", {})
    OnRetryTick({owner:retiring, GetRoSGNode:FixtureEventNode})
    check_value("Retired schedule cannot consume a replacement after setup failure", true, m.regTask = invalid and m.retryTimer.IsSameNode(replacement))
    OnRetryTick({owner:replacement, GetRoSGNode:FixtureEventNode})
    check_value("New schedule starts registration when transport returns", true, m.retryTimer = invalid and m.regTask.IsSameNode(m.nextTask) and m.nextTask.control = "RUN")
end sub

sub CheckSetupFailureDiagnosis()
    for each status in ["http_401", "http_403", "http_503", "transport_error"]
        ResetSetup()
        m.nextTask = FixtureNode("", {})
        ShowSetup()
        OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:status, GetData:FixtureEventData})
        prefix = "Sin conexion."
        if status = "http_401" or status = "http_403" then prefix = "El servicio no permitió el acceso."
        if status = "http_503" then prefix = "El servicio devolvió un error HTTP."
        blocked = status = "http_401" or status = "http_403"
        if blocked
            check_value("Owned access refusal ends retries: " + status, true, Left(m.setupScreen.status, Len(prefix)) = prefix and m.retryTimer = invalid and not m.setupScreen.busy)
        else
            check_value("Owned setup failure preserves diagnosis and retry: " + status, true, Left(m.setupScreen.status, Len(prefix)) = prefix and m.retryTimer <> invalid and m.retryTimer.duration = 5)
        end if
    end for
end sub

sub CheckFailedObservers()
    for each stage in ["registration", "activation"]
        ResetSetup()
        m.retryDelay = 0
        m.renewing = true
        failed = FixtureNode("RUN", {rawResp:"success", error:"OnRenewError"})
        if stage = "registration"
            m.regTask = failed
        else
            m.actTask = failed
        end if
        OnRenewError({owner:failed, GetRoSGNode:FixtureEventNode, GetData:FixtureEventData})
        check_value("Failed " + stage + " detaches before retry", true, failed.observers.Count() = 0 and m.retryTimer <> invalid and m.regTask = invalid and m.actTask = invalid)
    end for
end sub

sub CheckHandoffObservers()
    ResetSetup()
    m.retryDelay = 0
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    registration = m.regTask
    m.trackedRegistration = registration
    m.nextTask = invalid
    OnRenewSnToken({owner:registration, GetRoSGNode:FixtureEventNode, payload:"synthetic-token", GetData:FixtureEventData})
    check_value("Registration detaches before allocating activation", 0, m.observersAtHandoff)
    check_value("Unavailable activation does not retain registration observers", true, registration.observers.Count() = 0 and m.retryTimer = invalid and m.regTask = invalid and Instr(1, m.setupScreen.status, "PORTAL-002") > 0)
end sub

sub CheckEnvelopeDiagnosis()
    for each code in ["non_json_response", "invalid_response"]
        ResetSetup()
        m.nextTask = FixtureNode("", {})
        ShowSetup()
        OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:code, GetData:FixtureEventData})
        prefix = "La respuesta del servicio no es válida."
        check_value("Invalid Portal response stays distinct from transport: " + code, true, Left(m.setupScreen.status, Len(prefix)) = prefix and m.retryTimer <> invalid and m.retryTimer.duration = 5)
    end for
end sub

sub CheckConflictDiagnosis()
    ResetSetup()
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"http_409", GetData:FixtureEventData})
    prefix = "El servicio devolvió HTTP 409 (conflicto)."
    check_value("An HTTP conflict is explicit without attributing a session cause", true, Left(m.setupScreen.status, Len(prefix)) = prefix and m.retryTimer.duration = 5)
end sub

sub CheckPrivateError()
    marker = "fixture-private-token"
    address = "https://private.invalid/resource?token=" + marker
    for each kind in ["transport", "http_prefix"]
        ResetSetup()
        m.nextTask = FixtureNode("", {})
        ShowSetup()
        errorText = "transport_error " + address
        expectedPrefix = "Sin conexion."
        if kind = "http_prefix"
            errorText = "http_503 " + address
            expectedPrefix = "El servicio devolvió un error HTTP."
        end if
        OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:errorText, GetData:FixtureEventData})
        expected = expectedPrefix + " Reintentando en 5 s..."
        check_value("Portal setup status omits private transport detail: " + kind, true, m.setupScreen.status = expected and Instr(1, m.setupScreen.status, marker) = 0 and Instr(1, m.setupScreen.status, address) = 0 and m.retryTimer <> invalid and m.retryTimer.duration = 5)
    end for
end sub

sub CheckTaskObserverRegistration()
    for each stage in ["registration", "activation"]
        for each fieldName in ["rawResp", "error"]
            ResetSetup()
            m.retryDelay = 0
            rejected = FixtureNode("", {})
            rejected.rejectField = fieldName
            m.nextTask = rejected
            if stage = "registration"
                RegisterAccount()
            else
                m.renewing = true
                registration = FixtureNode("RUN", {rawResp: "OnRenewSnToken", error: "OnRenewError"})
                m.regTask = registration
                OnRenewSnToken({owner: registration, payload: "synthetic", GetRoSGNode: FixtureEventNode, GetData: FixtureEventData})
            end if
            check_value("Rejected " + stage + " observer " + fieldName + " leaves no running owner", true, rejected.control = "STOP" and rejected.observers.Count() = 0 and m.regTask = invalid and m.actTask = invalid and m.renewing = false and m.retryTimer <> invalid and m.retryTimer.duration = 5)
        end for
    end for
end sub


sub CheckDecodedRegistration()
    for each payload in ["blank-token", "array-body"]
        ResetSetup()
        registration = FixtureNode("RUN", {rawResp:"OnRenewSnToken", error:"OnRenewError"})
        m.regTask = registration
        m.renewing = true
        m.retryDelay = 0
        m.lastOperation = ""
        m.nextTask = FixtureNode("", {})
        OnRenewSnToken({owner:registration, GetRoSGNode:FixtureEventNode, payload:payload, GetData:FixtureEventData})
        check_value("Malformed registration never starts activation: " + payload, true, m.lastOperation = "" and m.regTask = invalid and m.actTask = invalid and not m.renewing and m.retryTimer <> invalid and registration.observers.Count() = 0)
    end for

    for each payload in ["blank-serial", "missing-serial", "provided-serial"]
        ResetSetup()
        registration = FixtureNode("RUN", {rawResp:"OnRenewSnToken", error:"OnRenewError"})
        m.regTask = registration
        m.renewing = true
        m.lastOperation = ""
        m.nextTask = FixtureNode("", {})
        OnRenewSnToken({owner:registration, GetRoSGNode:FixtureEventNode, payload:payload, GetData:FixtureEventData})
        expected = "synthetic-tokenfixture-secret"
        if payload = "provided-serial" then expected = "fixture"
        check_value("Activation retains valid serial or derives missing serial: " + payload, true, m.newSn = expected and m.lastOperation = "active" and m.regTask = invalid and m.actTask.IsSameNode(m.nextTask))
    end for
end sub

sub FixtureHistoryRefresh(name as String)
end sub

sub FinishIntro()
    m.introDone = true
end sub

sub CheckSetupKeys()
    ResetSetup()
    m.top = {deferLibraryActivation:false}
    m.parses = 0
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    old = m.regTask
    check_value("Back cancels only the pending setup owner", true, onKeyEvent("back", true) and m.regTask = invalid and old.control = "STOP" and old.observers.Count() = 0)
    check_value("Canceled setup displays an explicit retry", true, not m.renewing and not m.setupScreen.busy and Instr(1,m.setupScreen.status,"OK") > 0)
    OnRenewSnToken({owner:old, GetRoSGNode:FixtureEventNode, payload:"late", GetData:FixtureEventData})
    check_value("Canceled task cannot advance registration", true, m.parses = 0 and m.actTask = invalid)
    m.nextTask = FixtureNode("", {})
    check_value("Key release cannot restart setup", false, onKeyEvent("OK", false))
    check_value("OK starts one fresh owned registration", true, onKeyEvent("OK", true) and m.regTask <> invalid and m.regTask.IsSameNode(m.nextTask) and m.setupScreen.busy)
    check_value("Repeated OK cannot replace running registration", false, onKeyEvent("OK", true))
    if m.regTask <> invalid then OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"http_403", GetData:FixtureEventData})
    check_value("Access denial cannot restart on OK", true, not onKeyEvent("OK", true) and m.regTask = invalid and m.retryTimer = invalid)
    ResetSetup()
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
    retry = m.retryTimer
    check_value("Back also cancels the scheduled retry", true, onKeyEvent("back", true) and m.retryTimer = invalid and retry.control = "stop")
    OnRetryTick({owner:retry, GetRoSGNode:FixtureEventNode})
    check_value("Retired retry remains inert", true, m.regTask = invalid and not m.renewing)

    ResetSetup()
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    m.rejectTimer = true
    OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
    check_value("Unavailable timer offers explicit retry without showing spinner", true, m.retryTimer = invalid and not m.setupScreen.busy and Instr(1,m.setupScreen.status,"OK") > 0)
    m.nextTask = FixtureNode("", {})
    check_value("OK recovers the transient unscheduled error", true, onKeyEvent("OK", true) and m.regTask <> invalid and m.regTask.IsSameNode(m.nextTask))
    registration = m.regTask
    m.nextTask = FixtureNode("", {})
    OnRenewSnToken({owner:registration, GetRoSGNode:FixtureEventNode, payload:"authorized-fixture", GetData:FixtureEventData})
    activation = m.actTask
    canceled = onKeyEvent("back", true)
    check_value("Back retires the current activation rather than its old registration", true, canceled and m.regTask = invalid and m.actTask = invalid and activation.control = "STOP" and activation.observers.Count() = 0)
    ResetSetup()
    m.nextTask = FixtureNode("", {})
    ShowSetup()
    for each delay in [5,10,20,40,60]
        OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
        check_value("Startup backoff schedules " + delay.ToStr(), true, m.retryTimer <> invalid and m.retryTimer.duration = delay)
        m.nextTask = FixtureNode("", {})
        OnRetryTick({owner:m.retryTimer, GetRoSGNode:FixtureEventNode})
    end for
    previous = m.regTask
    OnRenewError({owner:previous, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
    check_value("Exhausted startup retry stops spinner and offers explicit retry", true, m.retryTimer = invalid and not m.setupScreen.busy and m.setupRetryAllowed = true and Instr(1,m.setupScreen.status,"OK") > 0)
    m.nextTask = FixtureNode("", {})
    check_value("Explicit retry starts new startup budget", true, onKeyEvent("OK", true) and m.retryDelay = 0 and m.regTask <> invalid)
    if m.regTask <> invalid then OnRenewError({owner:m.regTask, GetRoSGNode:FixtureEventNode, payload:"transport_error", GetData:FixtureEventData})
    check_value("Fresh startup budget retries first at five seconds", true, m.retryTimer <> invalid and m.retryTimer.duration = 5)
    m.authDone = true
    check_value("A saved authenticated context does not consume setup retry commands", false, onKeyEvent("OK", true))
    m.authDone = false
    m.setupScreen.visible = false
    check_value("A hidden setup does not consume retry commands", false, onKeyEvent("OK", true))
end sub
