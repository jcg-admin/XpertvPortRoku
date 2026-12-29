sub Main()
    RunAppEntry()
    fixture = GetGlobalAA()
    if FixtureFailedAllocation() <> ""
        check_value("Missing allocation blocks all screen effects", true, fixture.bootstrapCalls.Count() = 0 and fixture.bootstrapWaits = 0)
    else if fixture.bootstrapInvalidScene
        check_value("Invalid scene prevents showing the screen", false, fixture.bootstrapShown)
        check_value("Invalid scene prevents entering the wait loop", 0, fixture.bootstrapWaits)
        if ExpectNoBootstrapFallback()
            check_value("Failed BootstrapScene does not fall back to MainScene", "port:bootstrap:scene:BootstrapScene", fixture.bootstrapCalls.Join(":"))
        end if
    end if
end sub

function FixturePort() as Dynamic
    if FixtureFailedAllocation() = "port" then return invalid
    return {name:"bootstrap"}
end function

function FixtureScreen() as Dynamic
    m.failures = 0
    fixture = GetGlobalAA()
    fixture.bootstrapCalls = []
    fixture.bootstrapWaits = 0
    fixture.bootstrapInvalidScene = false
    fixture.bootstrapShown = false
    if FixtureFailedAllocation() = "screen" then return invalid
    return {setMessagePort:FixtureSetPort, CreateScene:FixtureCreateScene, show:FixtureShow}
end function

sub FixtureSetPort(port as Dynamic)
    if port = invalid
        GetGlobalAA().bootstrapCalls.Push("port:invalid")
        return
    end if
    GetGlobalAA().bootstrapCalls.Push("port:" + port.name)
end sub

function FixtureCreateScene(name as String) as Dynamic
    fixture = GetGlobalAA()
    fixture.bootstrapCalls.Push("scene:" + name)
    if FixtureFailedAllocation() = "" then check_value("Requested scene name is declared by the embedded library", EmbeddedSceneName(), name)
    fixture.bootstrapInvalidScene = name <> EmbeddedSceneName() or FixtureRejectScene()
    if fixture.bootstrapInvalidScene then return invalid
    return {name:name}
end function

sub FixtureShow()
    GetGlobalAA().bootstrapCalls.Push("show")
    GetGlobalAA().bootstrapShown = true
end sub

function FixtureEventType(event as Object) as String
    return event.kind
end function

function FixtureScreenClosed() as Boolean
    return m.closed
end function

function FixtureWait(timeout as Integer, port as Dynamic) as Object
    fixture = GetGlobalAA()
    fixture.bootstrapWaits = fixture.bootstrapWaits + 1
    count = fixture.bootstrapWaits
    if count = 1
        if fixture.bootstrapInvalidScene or FixtureFailedAllocation() <> "" then return {kind:"roSGScreenEvent", closed:true, isScreenClosed:FixtureScreenClosed}
        check_value("Bootstrap supplies the port before showing the Scene", "port:bootstrap:scene:" + EmbeddedSceneName() + ":show", fixture.bootstrapCalls.Join(":"))
        check_value("The event loop waits on its installed port", "0:bootstrap", timeout.ToStr() + ":" + port.name)
        return {kind:"roInputEvent", closed:true, isScreenClosed:FixtureScreenClosed}
    end if
    if count = 2 then return {kind:"roSGScreenEvent", closed:false, isScreenClosed:FixtureScreenClosed}
    check_value("Only a closing screen event ends the wait loop", 3, count)
    return {kind:"roSGScreenEvent", closed:true, isScreenClosed:FixtureScreenClosed}
end function
