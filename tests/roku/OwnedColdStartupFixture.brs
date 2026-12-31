function ObserveFixture(field as String, observer as String) as Boolean
    GetGlobalAA().startupObservations.Push(field)
    return GetGlobalAA().rejectedStartupObserver <> field
end function
sub UnobserveFixture(field as String)
    GetGlobalAA().startupRetirements.Push(field)
end sub
sub FocusFixture(focused as Boolean)
    m.focused = focused
end sub
sub FixtureHistoryRefresh(name as String)
end sub
function FixtureScreen() as Object
    return {visible:false,busy:false,start:false,focused:false,ObserveField:ObserveFixture,UnobserveField:UnobserveFixture,SetFocus:FocusFixture,CallFunc:FixtureHistoryRefresh}
end function
function FixtureLookup(name as String) as Dynamic
    return m.nodes[name]
end function
function v4a26() as Boolean
    m.authReads = m.authReads + 1
    m.allSignalsInstalled = GetGlobalAA().startupObservations.Count() = 4
    return m.cachedSession
end function
sub RetryCachedWatchMigration()
    m.cachedMigrationAttempts += 1
    m.cachedMigrationBeforeHome = m.homeScreen.visible <> true and m.enteredHome <> true
end sub
function CurrentWatchScope() as Dynamic
    return m.cachedWatchScope
end function
function WatchStorageUnavailable() as Boolean
    return m.cachedWatchStorageUnavailable = true
end function
sub RegisterAccount()
    m.activationStartedAfterHome = m.homeScreen.visible = true and m.homeScreen.start = true
    m.renewing = true
    m.activationEntries = m.activationEntries + 1
end sub
sub PlayStartupIntro()
    m.introStarts = m.introStarts + 1
end sub
function IdentityTitle() as String
    return m.fields.title
end function
function IdentityVersion() as String
    return m.fields.major_version + "." + m.fields.minor_version + "." + m.fields.build_version
end function
sub ResetStartup(cached as Boolean)
    m.cachedSession = cached
    m.cachedWatchScope = "existing-fixture-scope"
    m.cachedWatchStorageUnavailable = false
    m.renewing = false
    m.portalRenewalRequired = false
    m.retryTimer = invalid
    m.retryAllocations = 0
    m.cachedMigrationAttempts = 0
    m.cachedMigrationBeforeHome = false
    m.activationStartedAfterHome = false
    m.activationEntries = 0
    m.introStarts = 0
    m.authReads = 0
    m.mainUiActivated = false
    m.libraryUiInitialized = false
    m.libraryActivationStarted = false
    m.libraryActivationRetired = false
    GetGlobalAA().startupObservations = []
    GetGlobalAA().startupRetirements = []
    GetGlobalAA().rejectedStartupObserver = ""
    m.top = {nodes:{}, FindNode:FixtureLookup, ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, GetParent:FixtureParent, libraryStartRequested:false, libraryActivationStatus:"idle", attached:true}
    for each name in ["setupScreen","homeScreen","settingsScreen"]
        m.top.nodes[name] = FixtureScreen()
    end for
end sub
function FixtureParent() as Dynamic
    if m.attached then return {id:"host"}
    return invalid
end function
sub Main()
    m.failures = 0
    ResetStartup(false)
    InitScene()
    check_value("Cold startup enters the existing automatic activation once", 1, m.activationEntries)
    FinishIntro()
    check_value("Cold startup waits for activation before showing Home", false, m.top.nodes.homeScreen.visible)
    ResetStartup(true)
    InitScene()
    FinishIntro()
    check_value("Replacing installed sources preserves a reusable session", true, m.top.nodes.homeScreen.visible and m.activationEntries = 0)
    m.top.nodes.homeScreen.start = false
    FinishIntro()
    check_value("Startup completion is consumed once", false, m.top.nodes.homeScreen.start)
    manualSource = {fields:FixtureManifest(),GetTitle:IdentityTitle,GetVersion:IdentityVersion}
    check_value("Settings reports identity from the manually installed manifest", FixtureIdentity(), ReadAppTitleVersionLabel(manualSource))
    if CheckStartupScopeRecovery() then VerifyStartupScopeRecovery()
    if CheckExplicitActivation()
        VerifyExplicitActivation(false)
        VerifyExplicitActivation(true)
    end if
    if CheckLibraryActivation()
        VerifyLibraryActivation(false)
        VerifyLibraryActivation(true)
        ResetStartup(false)
        m.top.deferLibraryActivation = true
        m.top.nodes.Delete("settingsScreen")
        InitScene()
        ActivateMainUi()
        check_value("Library without a required child stays dormant", true, m.authReads = 0 and m.activationEntries = 0 and m.introStarts = 0 and not m.mainUiActivated)
    end if
    if CheckLibraryAck()
        ResetStartup(false)
        InitScene()
        m.top.libraryStartRequested = true
        OnLibraryStartRequested()
        check_value("Legacy scene does not publish a library acknowledgement", "idle", m.top.libraryActivationStatus)
        ResetStartup(false)
        m.top.deferLibraryActivation = true
        m.top.libraryStartRequested = true
        OnLibraryStartRequested()
        check_value("Request before Init remains pending", "idle", m.top.libraryActivationStatus)
        InitScene()
        check_value("Initialized attached library consumes pending request", "ready", m.top.libraryActivationStatus)
        check_value("Library acknowledges after UI focus and intro setup", true, m.setupScreen.focused and m.introStarts = 1)
        OnLibraryStartRequested()
        check_value("Duplicate request preserves ready without starting twice", true, m.introStarts = 1 and m.top.libraryActivationStatus = "ready")
        ResetStartup(false)
        m.top.deferLibraryActivation = true
        m.top.nodes.Delete("settingsScreen")
        InitScene()
        m.top.libraryStartRequested = true
        OnLibraryStartRequested()
        check_value("Incomplete library refuses without authentication", true, m.top.libraryActivationStatus = "failed" and m.authReads = 0)
        ResetStartup(false)
        m.top.deferLibraryActivation = true
        m.top.attached = false
        InitScene()
        m.top.libraryStartRequested = true
        OnLibraryStartRequested()
        check_value("Detached library refuses without authentication", true, m.top.libraryActivationStatus = "failed" and m.authReads = 0)
    end if
    if CheckLibraryRetirement() then VerifyLibraryRetirement()
    if CheckObserverRejection()
        for each field in ["action","showSettings","sessionStale","showDebug"]
            ResetStartup(true)
            GetGlobalAA().rejectedStartupObserver = field
            m.top.deferLibraryActivation = true
            InitScene()
            m.top.libraryStartRequested = true
            OnLibraryStartRequested()
            check_value("Rejected " + field + " cannot acknowledge ready", true, m.top.libraryActivationStatus = "failed" and m.authReads = 0 and m.introStarts = 0)
            check_value("Rejected " + field + " retires the successful observer siblings", 3, GetGlobalAA().startupRetirements.Count())
            OnLibraryStartRequested()
            check_value("Rejected " + field + " cannot restart", true, m.authReads = 0 and m.introStarts = 0 and m.top.libraryActivationStatus = "failed")
        end for
    end if
    print "FAILURES="; m.failures.ToStr()
end sub

sub VerifyExplicitActivation(cached as Boolean)
    ResetStartup(cached)
    InitScene()
    registrations = 1
    if cached then registrations = 0
    check_value("Legacy init wires signals before starting the UI", true, m.allSignalsInstalled and m.authReads = 1 and m.introStarts = 1 and m.activationEntries = registrations and m.setupScreen.focused)
    ActivateMainUi()
    check_value("Explicit activation does not repeat auth, intro, or observer wiring", true, m.allSignalsInstalled and m.authReads = 1 and m.introStarts = 1 and m.activationEntries = registrations and GetGlobalAA().startupObservations.Count() = 4)
end sub

sub VerifyLibraryActivation(cached as Boolean)
    ResetStartup(cached)
    m.top.deferLibraryActivation = true
    InitScene()
    check_value("Library construction only wires observers", true, m.authReads = 0 and m.activationEntries = 0 and m.introStarts = 0 and GetGlobalAA().startupObservations.Count() = 4)
    check_value("Dormant library does not claim remote keys", false, onKeyEvent("OK", true))
    ActivateMainUi()
    ActivateMainUi()
    registrations = 1
    if cached then registrations = 0
    check_value("Library activation runs once after observer wiring", true, m.allSignalsInstalled and m.authReads = 1 and m.introStarts = 1 and m.activationEntries = registrations)
end sub

function FixtureUnexpectedRetryTimer() as Dynamic
    m.retryAllocations += 1
    return invalid
end function

sub VerifyStartupScopeRecovery()
    ResetStartup(true)
    m.cachedWatchScope = invalid
    InitScene()
    check_value("Cached technical activation is not delayed while intro starts", true, m.activationEntries = 0 and m.authReads = 1)
    check_value("Cached migration retries locally before Home is visible", true, m.cachedMigrationAttempts = 1 and m.cachedMigrationBeforeHome)
    FinishIntro()
    check_value("Missing persistence scope starts one technical repair after visible Home", true, m.activationEntries = 1 and m.activationStartedAfterHome and m.homeScreen.visible)
    check_value("Scope repair is not forced session renewal", false, m.portalRenewalRequired)
    if m.renewing = true then RenewFailed("transport_error")
    check_value("Failed scope repair keeps usable Home without scheduling a retry", true, m.homeScreen.visible and m.retryTimer = invalid and m.retryAllocations = 0)
    FinishIntro()
    TryEnterHome()
    check_value("Repeated intro and Home entry do not repeat scope repair", 1, m.activationEntries)
    ActivateMainUi()
    check_value("Duplicate startup cannot repeat the cached migration", 1, m.cachedMigrationAttempts)
    ResetStartup(false)
    m.cachedWatchScope = invalid
    InitScene()
    m.authDone = true
    FinishIntro()
    check_value("Fresh activated startup does not add a second repair for absent scope", true, m.activationEntries = 1 and m.homeScreen.visible)
    check_value("Fresh technical activation does not retry an unrelated cached migration", 0, m.cachedMigrationAttempts)

    ResetStartup(true)
    m.cachedWatchScope = invalid
    m.cachedWatchStorageUnavailable = true
    InitScene()
    FinishIntro()
    check_value("Uncertain watch storage preserves technical authorization", true, m.authDone and m.homeScreen.visible and m.authReads=1)
    check_value("Uncertain watch storage must not force technical renewal", 0, m.activationEntries)
    TryEnterHome()
    check_value("Uncertain storage consumes startup repair without registration", true, not m.startupScopeRecoveryPending and m.activationEntries=0)
end sub

sub VerifyLibraryRetirement()
    ResetStartup(false)
    m.top.deferLibraryActivation = true
    InitScene()
    OnLibraryStartRequested()
    check_value("Default false request leaves dormant library available", true, m.top.libraryActivationStatus="idle" and m.libraryActivationRetired<>true and m.activationEntries=0)
    m.top.libraryStartRequested = true
    OnLibraryStartRequested()
    check_value("Embedded activation owns registration before retirement", true, m.renewing and m.mainUiActivated and m.top.libraryActivationStatus = "ready")
    task = {control:"RUN",UnobserveField:UnobserveFixture}
    timer = {control:"start",UnobserveField:UnobserveFixture}
    m.regTask = task
    m.retryTimer = timer
    m.introTimer = {control:"start",UnobserveField:UnobserveFixture}
    intro = m.introTimer
    m.top.libraryStartRequested = false
    OnLibraryStartRequested()
    check_value("Host revocation retires embedded activation and owned work", true, not m.mainUiActivated and not m.renewing and m.regTask = invalid and m.retryTimer = invalid and m.introTimer = invalid and task.control = "STOP" and timer.control = "stop" and intro.control = "stop" and m.top.libraryActivationStatus = "retired")
    retiredObservers = GetGlobalAA().startupRetirements.Count()
    OnLibraryStartRequested()
    check_value("Duplicate revocation does not retire resources twice", true, GetGlobalAA().startupRetirements.Count()=retiredObservers)
    m.top.libraryStartRequested = true
    OnLibraryStartRequested()
    ActivateMainUi()
    check_value("Retired root cannot activate again or claim keys", true, not m.mainUiActivated and m.activationEntries = 1 and not onKeyEvent("OK",true))
    ResetStartup(false)
    InitScene()
    m.top.libraryStartRequested = false
    OnLibraryStartRequested()
    check_value("Legacy Scene retirement signal does not stop its own startup", true, m.mainUiActivated and m.renewing and m.activationEntries = 1)
end sub
