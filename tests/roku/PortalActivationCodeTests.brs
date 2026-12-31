function v4a26() as Boolean
    return m.session <> invalid or m.priorSession <> invalid
end function
function v4a25() as Object
    if m.session <> invalid then return m.session
    if m.priorSession <> invalid then return m.priorSession
    return {}
end function
function FixtureMigrationRegistry() as Dynamic
    m.migrationRequests++
    ' Simula imposibilidad de almacenamiento después de renovar la sesión.
    return invalid
end function
sub FixtureRetirePlayback(name as String)
end sub
sub FixtureUnobserve(field as String)
end sub

function FixtureReadPayload() as Object
    return m.payload
end function

function FixtureEventOwner() as Object
    return m.owner
end function

function FixtureSameNode(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function

function FixtureObserve(field as String, callback as String) as Boolean
    return true
end function

function FixtureEvent(node as Object, data as Object) as Object
    return {owner:node, payload:data, GetRoSGNode:FixtureEventOwner, GetData:FixtureReadPayload}
end function

function Api_OpTask(operation as String, args as Object) as Object
    m.operations.Push(operation)
    return {fixtureId:m.operations.Count(), control:"", ObserveField:FixtureObserve, UnobserveField:FixtureUnobserve, IsSameNode:FixtureSameNode}
end function

function Api_ParseOp(payload as Object) as Object
    return payload
end function

function v4a27() as Object
    if m.rejectTechnicalIdentity = true then return invalid
    return {drmId:"synthetic", reserve1:"synthetic"}
end function

function v4a34() as Object
    return {}
end function

function v4a21() as Dynamic
    if m.missingKit = true then return invalid
    return {}
end function

function v4a16(input as String) as String
    m.unexpectedProfileRead = true
    return ""
end function

function v4a21_activeKv() as String
    return "test"
end function

function v4a23(session as Object) as Boolean
    if m.rejectSessionSave = true then return false
    m.session = session
    return true
end function

sub RenewFailed(reason as String)
    m.failure = reason
    m.renewing = false
end sub

sub ShowHome()
end sub

sub TryEnterHome()
    m.enteredHome = true
end sub

sub RunActivation(data as Object)
    m.operations = []
    m.session = invalid
    m.migrationRequests = 0
    m.failure = invalid
    m.regTask = invalid
    m.actTask = invalid
    m.retryTimer = invalid
    m.unexpectedProfileRead = false
    m.setupScreen = {busy:true}
    m.homeScreen = {CallFunc:FixtureRetirePlayback}
    m.enteredHome = false
    m.authDone = false
    RegisterAccount()
    registration = m.regTask
    OnRenewSnToken(FixtureEvent(registration, {snToken:"test-token", sn:"test-sn"}))
    activation = m.actTask
    OnRenewActive(FixtureEvent(activation, data))
    m.completed = m.authDone and m.enteredHome and not m.renewing and m.failure = invalid and m.session <> invalid
end sub

sub Main()
    m.failures = 0
    RunActivation({userId:"test", portalCode:"direct-code", portalCodeList:[{portalCode:"listed-code"}]})
    check_value("Automatic activation uses only Portal task operations", true, FormatJson(m.operations) = "[""snToken"",""active""]" and not m.unexpectedProfileRead)
    check_value("Valid first listed code retains precedence", true, m.completed and m.session.portalCode = "listed-code")
    if CheckActivationWatchScope() then check_value("Conflicting activation provider does not bind watch scope", invalid, m.session.watchScope)

    RunActivation({userId:"test", portalCode:"direct-code", portalCodeList:[{}]})
    check_value("Incomplete listed entry falls back to direct code", true, m.completed and m.session.portalCode = "direct-code")

    RunActivation({userId:"test", portalCodeList:[{portalCode:8}]})
    check_value("Non-text listed code falls back to established default", true, m.completed and m.session.portalCode = "masnew")

    RunActivation({userId:"test", portalCode:"direct-code", portalCodeList:[]})
    check_value("Empty list retains the direct Portal code", true, m.completed and m.session.portalCode = "direct-code")
    if CheckActivationWatchScope() then check_value("Owned explicit activation binds private watch scope", true, m.session.watchScope <> invalid and Left(m.session.watchScope,3) = "v1:")

    RunActivation({userId:"test"})
    check_value("Missing optional code retains the existing default", true, m.completed and m.session.portalCode = "masnew")
    if CheckActivationWatchScope() then check_value("Default technical activation binds local scope", true, m.session.watchScope <> invalid and Left(m.session.watchScope,3) = "v1:")

    if CheckActivationWatchScope()
        RunActivation({userId:"test", portalCode:"direct-code", portalCodeList:[{portalCode:"   "}]})
        check_value("Blank listed code cannot replace a usable direct provider",true,m.completed and m.session.portalCode="direct-code")
        check_value("Explicit malformed provider evidence does not bind persistence",invalid,m.session.watchScope)
        RunActivation({userId:"test", portalCode:"   "})
        check_value("Blank optional direct code retains established default for transport",true,m.completed and m.session.portalCode="masnew")
        check_value("Blank provider evidence cannot assign default local persistence",invalid,m.session.watchScope)
    end if

    RunActivation({portalCode:"direct-code"})
    check_value("Missing user still rejects activation", true, not m.completed and m.failure = "portal_activation_response_invalid")
    if CheckMigrationBinding()
        oldScope = WatchScopeDigest(WatchScopePair("direct-code", "old"))
        m.priorSession = {portalCode:"direct-code",userId:"old",watchScope:oldScope}
        RunActivation({userId:"new",portalCode:"direct-code"})
        check_value("Owned renewal persists proven migration binding after rotation",true,m.completed and oldScope<>invalid and m.session.watchMigrationScope=oldScope and m.session.watchMigrationBinding<>invalid and m.session.watchMigrationBinding=WatchMigrationBinding(oldScope,m.session.watchScope))
        m.priorSession = m.session
        check_value("Renewal-provided binding stays readable with rotated identity",oldScope,CurrentWatchScope())
        m.priorSession = invalid

        m.rejectSessionSave = true
        RunActivation({userId:"new",portalCode:"direct-code"})
        check_value("Rejected technical session save cannot advance Home",true,not m.authDone and not m.enteredHome and m.failure = "portal_session_storage_unavailable")
        m.priorSession = {portalCode:"direct-code",userId:"old",watchScope:oldScope}
        RunActivation({userId:"new",portalCode:"direct-code"})
        check_value("Rejected session storage must not migrate watch rows",0,m.migrationRequests)
        check_value("Rejected activation keeps previous technical session",true,not m.authDone and m.session=invalid and v4a25().watchScope=oldScope)
        m.priorSession = invalid
        m.rejectSessionSave = false
        m.operations = []
        m.regTask = invalid
        m.failure = invalid
        m.rejectTechnicalIdentity = true
        RegisterAccount()
        check_value("Unavailable technical identity prevents activation transport",true,m.failure="portal_session_storage_unavailable" and m.operations.Count()=0 and m.regTask=invalid)
        m.rejectTechnicalIdentity = false
    end if
    m.operations = []
    m.failure = invalid
    m.missingKit = true
    RegisterAccount()
    check_value("Missing bundled kit blocks account requests before transport", true, m.failure = "portal_config_unavailable" and m.operations.Count() = 0 and not m.renewing)
    print "FAILURES=";m.failures
end sub
