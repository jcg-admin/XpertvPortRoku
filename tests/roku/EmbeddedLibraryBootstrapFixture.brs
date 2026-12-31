sub Main()
    TestBootstrap("ready")
    TestBootstrap("invalid-child")
    TestBootstrap("refused")
    TestBootstrap("wrong-type")
    TestBootstrap("missing-ack")
    TestBootstrap("timeout")
    TestBootstrap("failure")
    TestBootstrap("observer")
    TestBootstrap("timer")
    TestBootstrap("no-loader")
    TestBootstrap("foreign-loader")
    TestBootstrap("foreign-timer")
    TestBootstrap("async-ack")
    TestBootstrap("foreign-root")
    TestBootstrap("ack-observer")
    TestBootstrap("request-rejected")
    TestBootstrap("activation-timer")
    TestBootstrap("sync-ready")
    TestBootstrap("global-unavailable")
    if IncludeActivationDeadlineRace() then TestBootstrap("activation-expiry-before-request")
    if IncludeRetirementCases()
        TestRetirementOrder("retire-async")
        TestRetirementOrder("retire-timeout")
    end if
end sub

sub PrepareBootstrap(scenario as String)
    m.mode = scenario
    m.global = {fixtureUnavailable:scenario = "global-unavailable", HasField:FixtureGlobalHasField, AddFields:FixtureGlobalAddFields, SetField:FixtureGlobalSetField}
    m.creates = 0
    m.calls = 0
    m.revocations = 0
    m.revokedBeforeDetach = false
    m.removes = 0
    m.loaderRemoves = 0
    m.loaderRetiredBeforeDetach = false
    m.ownerFirst = false
    m.loader = { role: "loader", IsSameNode: FixtureSameNode, loadStatus: "", uri: "", observed: false, ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve }
    m.errorLabel = { visible: false, text: "" }
    m.deadline = { role: "deadline", IsSameNode: FixtureSameNode, control: "", ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve }
    m.activation = { role: "activation", IsSameNode: FixtureSameNode, control: "",
        ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve }
    m.retirement = { role: "retirement", IsSameNode: FixtureSameNode, control: "", ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve }
    m.sentinel = { visible:true, role: "exact-root", CallFunc: FixtureCall, scene: m, observed: false,
        libraryStartRequested: false, libraryActivationStatus: "idle", IsSameNode: FixtureSameNode,
        ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve, SetField: FixtureRequest }
    m.top = { librarySignalOwner: invalid, libraryStatus: "", bootstrapCode: "", FindNode: FixtureFindNode, CreateChild: FixtureCreate, RemoveChild: FixtureRemove }
    scene = m
    m.top.scene = scene
    m.loader.scene = scene
    m.deadline.scene = scene
    m.activation.scene = scene
    m.retirement.scene = scene
end sub

sub TestBootstrap(scenario as String)
    PrepareBootstrap(scenario)
    Init()
    if scenario = "observer" or scenario = "timer" or scenario = "no-loader" or scenario = "global-unavailable"
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.loader.uri = "" and m.creates = 0, scenario)
        if scenario = "observer" then VerifyBootstrap(m.loaderRemoves = 1 and m.loaderRetiredBeforeDetach and m.libraryLoader = invalid, scenario + "-detach")
        if scenario <> "observer" then VerifyBootstrap(m.loaderRemoves = 0, scenario + "-detach")
        VerifyBootstrapError(scenario)
        VerifyBootstrapCode(scenario)
        return
    end if
    if scenario = "sync-ready"
        VerifyBootstrap(m.top.libraryStatus = "activating" and m.libraryPending and m.deadline.control = "stop" and m.activation.control = "start", scenario + "-local")
    else
        VerifyBootstrap(m.loader.observed and m.global.xprEmbeddedLibrary = true and m.loader.uri = "pkg:/lib/xupertv-lib.zip" and m.deadline.control = "start", scenario + "-local")
    end if
    if scenario = "foreign-loader"
        m.loader.loadStatus = "ready"
        OnLibraryLoadStatus(MakeFixtureEvent({role:"old-loader"}))
        VerifyBootstrap(m.libraryPending and m.top.librarySignalOwner = invalid and m.creates = 0, scenario + "-owner")
    else if scenario = "foreign-timer"
        OnLibraryTimeout(MakeFixtureEvent({role:"other-timer"}))
        VerifyBootstrap(m.libraryPending and m.top.libraryStatus = "loading" and m.loaderRemoves = 0, scenario + "-owner")
    end if
    if scenario = "timeout"
        m.loader.loadStatus = "loading"
        OnLibraryTimeout(MakeFixtureEvent(m.deadline))
    else if scenario = "failure"
        m.loader.loadStatus = "failed"
        OnLibraryLoadStatus(MakeFixtureEvent(m.loader))
    end if
    m.loader.loadStatus = "ready"
    OnLibraryLoadStatus(MakeFixtureEvent(m.loader))
    if scenario = "async-ack" or scenario = "foreign-root" or scenario = "sync-ready"
        VerifyBootstrap(m.top.libraryStatus = "activating" and m.activation.control = "start" and m.sentinel.observed, scenario + "-waiting")
        foreign = { role: "retired-root", libraryActivationStatus: "ready" }
        OnLibraryActivationStatus(MakeFixtureEvent(foreign))
        OnLibraryTimeout(MakeFixtureEvent(m.deadline))
        VerifyBootstrap(m.top.libraryStatus = "activating", scenario + "-owner")
        m.sentinel.libraryActivationStatus = "ready"
        OnLibraryActivationStatus(MakeFixtureEvent(m.sentinel))
    else if scenario = "missing-ack" or scenario = "wrong-type"
        if scenario = "wrong-type"
            m.sentinel.libraryActivationStatus = "true"
            OnLibraryActivationStatus(MakeFixtureEvent(m.sentinel))
        end if
        VerifyBootstrap(m.top.libraryStatus = "activating", scenario + "-waiting")
        OnLibraryActivationTimeout(MakeFixtureEvent(m.activation))
    end if
    OnLibraryActivationStatus(MakeFixtureEvent(m.sentinel))
    OnLibraryActivationTimeout(MakeFixtureEvent(m.activation))
    OnLibraryLoadStatus(MakeFixtureEvent(m.loader))
    OnLibraryTimeout(MakeFixtureEvent(m.deadline))
    if BootstrapShouldSucceed(scenario)
        m.sentinel.role = "updated-exact-root"
        VerifyBootstrap(m.top.libraryStatus = "ready" and m.top.librarySignalOwner.role = "updated-exact-root" and m.creates = 1, scenario)
    else if scenario = "refused" or scenario = "wrong-type" or scenario = "missing-ack" or scenario = "ack-observer" or scenario = "request-rejected" or scenario = "activation-timer" or scenario = "activation-expiry-before-request"
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.creates = 1 and m.removes = 1, scenario)
    else if scenario = "invalid-child"
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.creates = 1, scenario)
    else
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.creates = 0, scenario)
    end if
    shouldCall = BootstrapShouldSucceed(scenario) or scenario = "refused" or scenario = "wrong-type" or scenario = "missing-ack" or scenario = "request-rejected"
    VerifyBootstrap((shouldCall and m.calls = 1 and m.ownerFirst) or (not shouldCall and m.calls = 0), scenario + "-activation")
    VerifyBootstrap(m.deadline.control = "stop" and not m.loader.observed and not m.sentinel.observed, scenario + "-retired")
    if BootstrapShouldSucceed(scenario)
        VerifyBootstrap(m.loaderRemoves = 0 and m.libraryLoader <> invalid, scenario + "-detach")
    else
        VerifyBootstrap(m.loaderRemoves = 1 and m.loaderRetiredBeforeDetach and m.libraryLoader = invalid, scenario + "-detach")
    end if
    VerifyBootstrapError(scenario)
    VerifyBootstrapCode(scenario)
    if IncludeRetirementCases() and (scenario = "missing-ack" or scenario = "wrong-type")
        VerifyBootstrap(m.revocations = 1 and m.revokedBeforeDetach and m.sentinel.libraryStartRequested = false, scenario + "-revocation")
    else if IncludeRetirementCases() and (scenario = "ready" or scenario = "activation-expiry-before-request")
        VerifyBootstrap(m.revocations = 0, scenario + "-revocation")
    end if
end sub

function BootstrapShouldSucceed(scenario as String) as Boolean
    return scenario = "ready" or scenario = "foreign-loader" or scenario = "foreign-timer" or scenario = "async-ack" or scenario = "foreign-root" or scenario = "sync-ready"
end function

function FixtureSameNode(other as Dynamic) as Boolean
    if other = invalid then return false
    return other.role = m.role
end function

function FixtureEventSender() as Dynamic
    return m.sender
end function

function FixtureEventData() as Dynamic
    return m.sender.libraryActivationStatus
end function

function MakeFixtureEvent(sender as Object) as Object
    return {sender:sender, GetRoSGNode:FixtureEventSender, GetData:FixtureEventData}
end function

sub VerifyBootstrapError(scenario as String)
    if BootstrapShouldSucceed(scenario)
        VerifyBootstrap(not m.errorLabel.visible, scenario + "-message")
    else
        VerifyBootstrap(m.errorLabel.visible and Left(m.errorLabel.text, Len("No se pudo iniciar XuperTV. Vuelve a abrir la aplicación.")) = "No se pudo iniciar XuperTV. Vuelve a abrir la aplicación.", scenario + "-message")
    end if
end sub


sub VerifyBootstrapCode(scenario as String)
    code = "BOOT-006"
    if BootstrapShouldSucceed(scenario)
        code = "BOOT-000"
    else if scenario = "timer"
        code = "BOOT-001"
    else if scenario = "observer" or scenario = "no-loader"
        code = "BOOT-002"
    else if scenario = "failure"
        code = "BOOT-003"
    else if scenario = "timeout"
        m.loader.loadStatus = "loading"
        code = "BOOT-004"
    else if scenario = "invalid-child"
        code = "BOOT-005"
    else if scenario = "missing-ack" or scenario = "wrong-type" or scenario = "activation-expiry-before-request"
        code = "BOOT-007"
    else if scenario = "ack-observer" or scenario = "request-rejected" or scenario = "activation-timer"
        code = "BOOT-008"
    else if scenario = "global-unavailable"
        code = "BOOT-009"
    end if
    suffix = "(" + code + ")"
    visibleCode = BootstrapShouldSucceed(scenario) or Right(m.errorLabel.text, Len(suffix)) = suffix
    VerifyBootstrap(m.top.bootstrapCode = code and visibleCode, scenario + "-code")
end sub

function FixtureObserve(field as String, callback as String) as Boolean
    if field = "loadStatus"
        if m.scene.mode = "observer" or m.scene.loader.uri <> "" or callback <> "OnLibraryLoadStatus" then return false
        m.scene.loader.observed = true
    else if field = "libraryActivationStatus"
        if callback <> "OnLibraryRetirementStatus" and (m.scene.mode = "ack-observer" or callback <> "OnLibraryActivationStatus") then return false
        m.observed = true
    else if callback = "OnLibraryRetirementTimeout"
        return field = "fire"
    else if callback = "OnLibraryActivationTimeout"
        return m.scene.mode <> "activation-timer" and field = "fire"
    else if m.scene.mode = "timer" or field <> "fire" or callback <> "OnLibraryTimeout"
        return false
    end if
    return true
end function

sub FixtureUnobserve(field as String)
    if field = "loadStatus" then m.scene.loader.observed = false
    if field = "libraryActivationStatus" then m.observed = false
end sub

function FixtureFindNode(id as String) as Dynamic
    if id = "bootstrapError" then return m.scene.errorLabel
    if id = "activationDeadline" then return m.scene.activation
    if id = "retirementDeadline" then return m.scene.retirement
    if id <> "libraryDeadline" then return invalid
    return m.scene.deadline
end function

function FixtureCreate(kind as String) as Dynamic
    if kind = "ComponentLibrary"
        if m.scene.mode = "no-loader" or m.scene.global.xprEmbeddedLibrary <> true then return invalid
        return m.scene.loader
    end if
    if kind <> "XuperTVLib:LibraryRoot" then return invalid
    m.scene.creates++
    if m.scene.mode = "invalid-child" then return invalid
    return m.scene.sentinel
end function

function FixtureCall(name as String) as Dynamic
    ' Reproduce una llamada sin retorno utilizable entre la aplicación y la biblioteca.
    return invalid
end function

function FixtureRequest(field as String, requested as Boolean) as Boolean
    if field = "libraryStartRequested" and not requested
        m.scene.revocations++
        m.libraryStartRequested = false
        if m.scene.mode <> "retire-async" and m.scene.mode <> "retire-timeout"
            m.libraryActivationStatus = "retired"
            if IncludeRetirementCallbacks() then OnLibraryRetirementStatus(MakeFixtureEvent(m.scene.sentinel))
        end if
        return true
    end if
    m.scene.calls++
    owner = m.scene.top.librarySignalOwner
    if owner = invalid then return false
    m.scene.ownerFirst = owner.role = "exact-root" and m.scene.top.libraryStatus = "activating" and m.observed and m.scene.activation.control = "start"
    if field <> "libraryStartRequested" or not requested or m.scene.mode = "request-rejected" then return false
    m.libraryStartRequested = true
    if m.scene.mode = "async-ack" or m.scene.mode = "foreign-root" or m.scene.mode = "sync-ready" or m.scene.mode = "missing-ack" or m.scene.mode = "wrong-type" or m.scene.mode = "retire-async" or m.scene.mode = "retire-timeout" then return true
    m.libraryActivationStatus = "ready"
    if m.scene.mode = "refused" then m.libraryActivationStatus = "failed"
    OnLibraryActivationStatus(MakeFixtureEvent(m.scene.sentinel))
    return true
end function

sub FixtureRemove(child as Object)
    if child.role = "exact-root"
        m.scene.removes++
        m.scene.revokedBeforeDetach = child.libraryStartRequested = false and not m.scene.libraryPending
    end if
    if child.role = "loader"
        m.scene.loaderRemoves++
        m.scene.loaderRetiredBeforeDetach = not child.observed and m.scene.deadline.control = "stop" and not m.scene.libraryPending
    end if
end sub

sub VerifyBootstrap(condition as Boolean, label as String)
    if condition
        print "PASS " + label
    else
        print "FAIL " + label
    end if
end sub


sub FixtureAfterLibraryUri()
    if m.mode <> "sync-ready" then return
    m.loader.loadStatus = "ready"
    OnLibraryLoadStatus(MakeFixtureEvent(m.loader))
end sub


function FixtureGlobalHasField(field as String) as Boolean
    return m.DoesExist(field)
end function

function FixtureGlobalAddFields(fields as Object) as Boolean
    if m.fixtureUnavailable then return false
    m.Append(fields)
    return true
end function

function FixtureGlobalSetField(field as String, value as Boolean) as Boolean
    if m.fixtureUnavailable then return false
    m[field] = value
    return true
end function

sub FixtureAfterActivationStart()
    if m.mode = "activation-expiry-before-request" then
        OnLibraryActivationTimeout(MakeFixtureEvent(m.activation))
    end if
end sub

sub TestRetirementOrder(scenario as String)
    PrepareBootstrap(scenario)
    Init()
    m.loader.loadStatus = "ready"
    OnLibraryLoadStatus(MakeFixtureEvent(m.loader))
    OnLibraryActivationTimeout(MakeFixtureEvent(m.activation))
    waiting = m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.libraryRetirementPending = true and m.sentinel.visible = false and m.removes = 0 and m.loaderRemoves = 0 and m.revocations = 1 and m.retirement.control = "start"
    VerifyBootstrap(waiting, scenario + "-waiting")
    foreign = {role:"foreign-root",libraryActivationStatus:"retired"}
    OnLibraryRetirementStatus(MakeFixtureEvent(foreign))
    VerifyBootstrap(m.removes = 0 and m.loaderRemoves = 0, scenario + "-foreign")
    if scenario = "retire-timeout"
        OnLibraryRetirementTimeout(MakeFixtureEvent({role:"foreign-timer"}))
        VerifyBootstrap(m.libraryRetirementPending = true and m.removes = 0, scenario + "-foreign-timer")
        OnLibraryRetirementTimeout(MakeFixtureEvent(m.retirement))
        VerifyBootstrap(m.libraryRetirementPending = false and m.sentinel.visible = false and m.removes = 0 and m.loaderRemoves = 0 and m.retirement.control = "stop", scenario + "-unconfirmed")
        m.sentinel.libraryActivationStatus = "retired"
        OnLibraryRetirementStatus(MakeFixtureEvent(m.sentinel))
        VerifyBootstrap(m.removes = 0 and m.top.libraryStatus = "failed", scenario + "-late")
    else
        m.sentinel.libraryActivationStatus = "retired"
        OnLibraryRetirementStatus(MakeFixtureEvent(m.sentinel))
        VerifyBootstrap(m.libraryRetirementPending = false and m.removes = 1 and m.loaderRemoves = 1 and m.retirement.control = "stop", scenario + "-confirmed")
        OnLibraryRetirementStatus(MakeFixtureEvent(m.sentinel))
        OnLibraryRetirementTimeout(MakeFixtureEvent(m.retirement))
        OnLibraryActivationStatus(MakeFixtureEvent(m.sentinel))
        VerifyBootstrap(m.removes = 1 and m.loaderRemoves = 1 and m.top.libraryStatus = "failed", scenario + "-duplicate")
    end if
end sub
