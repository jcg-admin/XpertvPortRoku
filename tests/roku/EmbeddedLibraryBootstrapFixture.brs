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
end sub

sub TestBootstrap(scenario as String)
    m.mode = scenario
    m.creates = 0
    m.calls = 0
    m.removes = 0
    m.loaderRemoves = 0
    m.loaderRetiredBeforeDetach = false
    m.ownerFirst = false
    m.loader = { role: "loader", IsSameNode: FixtureSameNode, loadStatus: "", uri: "", observed: false, ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve }
    m.errorLabel = { visible: false, text: "" }
    m.deadline = { role: "deadline", IsSameNode: FixtureSameNode, control: "", ObserveField: FixtureObserve, UnobserveField: FixtureUnobserve }
    m.sentinel = { role: "exact-root", CallFunc: FixtureCall, scene: m }
    m.top = { librarySignalOwner: invalid, libraryStatus: "", bootstrapCode: "", FindNode: FixtureFindNode, CreateChild: FixtureCreate, RemoveChild: FixtureRemove }
    scene = m
    m.top.scene = scene
    m.loader.scene = scene
    m.deadline.scene = scene
    Init()
    if scenario = "observer" or scenario = "timer" or scenario = "no-loader"
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.loader.uri = "" and m.creates = 0, scenario)
        if scenario = "observer" then VerifyBootstrap(m.loaderRemoves = 1 and m.loaderRetiredBeforeDetach and m.libraryLoader = invalid, scenario + "-detach")
        if scenario <> "observer" then VerifyBootstrap(m.loaderRemoves = 0, scenario + "-detach")
        VerifyBootstrapError(scenario)
        VerifyBootstrapCode(scenario)
        return
    end if
    VerifyBootstrap(m.loader.observed and m.loader.uri = "pkg:/lib/xupertv-lib.zip" and m.deadline.control = "start", scenario + "-local")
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
    OnLibraryLoadStatus(MakeFixtureEvent(m.loader))
    OnLibraryTimeout(MakeFixtureEvent(m.deadline))
    if BootstrapShouldSucceed(scenario)
        m.sentinel.role = "updated-exact-root"
        VerifyBootstrap(m.top.libraryStatus = "ready" and m.top.librarySignalOwner.role = "updated-exact-root" and m.creates = 1, scenario)
    else if scenario = "refused" or scenario = "wrong-type" or scenario = "missing-ack"
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.creates = 1 and m.removes = 1, scenario)
    else if scenario = "invalid-child"
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.creates = 1, scenario)
    else
        VerifyBootstrap(m.top.libraryStatus = "failed" and m.top.librarySignalOwner = invalid and m.creates = 0, scenario)
    end if
    shouldCall = BootstrapShouldSucceed(scenario) or scenario = "refused" or scenario = "wrong-type" or scenario = "missing-ack"
    VerifyBootstrap((shouldCall and m.calls = 1 and m.ownerFirst) or (not shouldCall and m.calls = 0), scenario + "-activation")
    VerifyBootstrap(m.deadline.control = "stop" and not m.loader.observed, scenario + "-retired")
    if BootstrapShouldSucceed(scenario)
        VerifyBootstrap(m.loaderRemoves = 0 and m.libraryLoader <> invalid, scenario + "-detach")
    else
        VerifyBootstrap(m.loaderRemoves = 1 and m.loaderRetiredBeforeDetach and m.libraryLoader = invalid, scenario + "-detach")
    end if
    VerifyBootstrapError(scenario)
    VerifyBootstrapCode(scenario)
end sub

function BootstrapShouldSucceed(scenario as String) as Boolean
    return scenario = "ready" or scenario = "foreign-loader" or scenario = "foreign-timer"
end function

function FixtureSameNode(other as Dynamic) as Boolean
    if other = invalid then return false
    return other.role = m.role
end function

function FixtureEventSender() as Dynamic
    return m.sender
end function

function MakeFixtureEvent(sender as Object) as Object
    return {sender:sender, GetRoSGNode:FixtureEventSender}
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
    end if
    suffix = "(" + code + ")"
    visibleCode = BootstrapShouldSucceed(scenario) or Right(m.errorLabel.text, Len(suffix)) = suffix
    VerifyBootstrap(m.top.bootstrapCode = code and visibleCode, scenario + "-code")
end sub

function FixtureObserve(field as String, callback as String) as Boolean
    if field = "loadStatus"
        if m.scene.mode = "observer" or m.scene.loader.uri <> "" or callback <> "OnLibraryLoadStatus" then return false
        m.scene.loader.observed = true
    else if m.scene.mode = "timer" or field <> "fire" or callback <> "OnLibraryTimeout"
        return false
    end if
    return true
end function

sub FixtureUnobserve(field as String)
    if field = "loadStatus" then m.scene.loader.observed = false
end sub

function FixtureFindNode(id as String) as Dynamic
    if id = "bootstrapError" then return m.scene.errorLabel
    if id <> "libraryDeadline" then return invalid
    return m.scene.deadline
end function

function FixtureCreate(kind as String) as Dynamic
    if kind = "ComponentLibrary"
        if m.scene.mode = "no-loader" then return invalid
        return m.scene.loader
    end if
    if kind <> "XuperTVLib:LibraryRoot" then return invalid
    m.scene.creates++
    if m.scene.mode = "invalid-child" then return invalid
    return m.scene.sentinel
end function

function FixtureCall(name as String) as Dynamic
    m.scene.calls++
    m.scene.ownerFirst = m.scene.top.librarySignalOwner.role = "exact-root" and m.scene.top.libraryStatus <> "ready"
    if name <> "ActivateLibraryUi" then return invalid
    if m.scene.mode = "refused" then return false
    if m.scene.mode = "wrong-type" then return "true"
    if m.scene.mode = "missing-ack" then return invalid
    return true
end function

sub FixtureRemove(child as Object)
    if child.role = "exact-root" then m.scene.removes++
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
