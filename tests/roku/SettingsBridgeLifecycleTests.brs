function NetHost() as String
    return "fixture.invalid:8787"
end function
function PcBridge_LoadHost() as String
    return NetHost()
end function
function FixtureTask(name as String) as Object
    m.created += 1
    return {fixtureId:m.created, IsSameNode:FixtureSame, UnobserveField:FixtureUnobserve, ObserveField:FixtureObserve}
end function
function FixtureSame(task as Object) as Boolean
    return m.fixtureId = task.fixtureId
end function
sub FixtureUnobserve(field as String)
    m.removed = field
end sub
sub FixtureObserve(field as String, observer as String)
end sub
function EventData() as Dynamic
    return m.value
end function
function EventNode() as Object
    return m.task
end function
function SafeStr(value as Dynamic) as String
    return value
end function
sub CompleteSuccess(task as Object)
    OnBridgePingResult({task:task, value:{ok:true, encoder:"fixture"},GetData:EventData,GetRoSGNode:EventNode})
end sub
sub ResetFixture()
    m.top = {visible:true, action:""}
    m.status = {}
    m.created = 0
    m.bridgePingTask = invalid
end sub
sub Main()
    m.failures = 0
    ResetFixture()
    TestBridgeConnection()
    previous = m.bridgePingTask
    check_value("Explicit Probar still starts one ping", true, m.created = 1 and previous.control = "RUN" and previous.action = "ping")
    buttonHandled = onKeyEvent("back", true)
    check_value("Back retires ping before requesting close", true, buttonHandled and m.top.action = "close" and m.bridgePingTask = invalid and previous.control = "STOP")
    m.top.visible = true
    m.status.text = ""
    CompleteSuccess(previous)
    check_value("Retired ping cannot update reopened Settings", "", m.status.text)

    ResetFixture()
    TestBridgeConnection()
    previous = m.bridgePingTask
    m.top.visible = false
    m.status.text = "previous"
    CompleteSuccess(previous)
    check_value("Hidden screen ignores result before observer runs", "previous", m.status.text)
    TestBridgeConnection()
    previous = m.bridgePingTask
    OnSettingsShown({value:false, GetData:EventData})
    check_value("External hide retires the current ping", true, m.bridgePingTask = invalid and previous.control = "STOP")

    ResetFixture()
    TestBridgeConnection()
    current = m.bridgePingTask
    CompleteSuccess(current)
    check_value("Current visible ping still succeeds", "0x34D399FF", m.status.color)
    check_value("Completed current ping has one owner", true, m.bridgePingTask = invalid and current.control = "STOP")
    print "FAILURES=";m.failures
end sub
