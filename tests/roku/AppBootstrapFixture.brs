sub Main()
    RunAppEntry()
    fixture = GetGlobalAA()
    if fixture.bootstrapInvalidScene
        check_value("Invalid scene prevents showing the screen", false, fixture.bootstrapShown)
        check_value("Invalid scene prevents entering the wait loop", 0, fixture.bootstrapWaits)
    end if
end sub

function FixturePort() as Object
    return {name:"bootstrap"}
end function

function FixtureScreen() as Object
    m.failures = 0
    fixture = GetGlobalAA()
    fixture.bootstrapCalls = []
    fixture.bootstrapWaits = 0
    fixture.bootstrapInvalidScene = false
    fixture.bootstrapShown = false
    return {setMessagePort:FixtureSetPort, CreateScene:FixtureCreateScene, show:FixtureShow}
end function

sub FixtureSetPort(port as Object)
    GetGlobalAA().bootstrapCalls.Push("port:" + port.name)
end sub

function FixtureCreateScene(name as String) as Dynamic
    fixture = GetGlobalAA()
    fixture.bootstrapCalls.Push("scene:" + name)
    check_value("Requested scene name is declared by the embedded library", EmbeddedSceneName(), name)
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

function FixtureWait(timeout as Integer, port as Object) as Object
    fixture = GetGlobalAA()
    fixture.bootstrapWaits = fixture.bootstrapWaits + 1
    count = fixture.bootstrapWaits
    if count = 1
        if fixture.bootstrapInvalidScene then return {kind:"roSGScreenEvent", closed:true, isScreenClosed:FixtureScreenClosed}
        check_value("Bootstrap supplies the port before showing the Scene", "port:bootstrap:scene:MainScene:show", fixture.bootstrapCalls.Join(":"))
        check_value("The event loop waits on its installed port", "0:bootstrap", timeout.ToStr() + ":" + port.name)
        return {kind:"roInputEvent", closed:true, isScreenClosed:FixtureScreenClosed}
    end if
    if count = 2 then return {kind:"roSGScreenEvent", closed:false, isScreenClosed:FixtureScreenClosed}
    check_value("Only a closing screen event ends the wait loop", 3, count)
    return {kind:"roSGScreenEvent", closed:true, isScreenClosed:FixtureScreenClosed}
end function
