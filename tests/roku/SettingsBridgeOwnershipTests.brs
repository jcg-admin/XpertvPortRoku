function FixturePing(id as Integer, host as String) as Object
    return {fixtureId:id, bridgeHost:host, control:"RUN", IsSameNode:FixtureSame, UnobserveField:FixtureUnobserve}
end function
function FixtureSame(node as Object) as Boolean
    return m.fixtureId = node.fixtureId
end function
sub FixtureUnobserve(name as String)
    m.ignored = name
end sub
function FixtureSource() as Object
    return m.node
end function
function FixtureData() as Dynamic
    return m.data
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function PcBridge_LoadHost() as String
    return m.configured
end function
sub PcBridge_SaveHost(host as String)
    m.configured = host
    if host = "off" then m.configured = ""
end sub
sub FixtureFocus(value as Boolean)
end sub
function FixtureTask(name as String) as Object
    stop
    return invalid
end function
sub RefreshBridgeLabel()
end sub
sub Main()
    m.failures = 0
    m.top = {visible:true, SetFocus:FixtureFocus}
    m.status = {text:"pendiente"}
    m.configured = "fixture.invalid:8787"
    pending = FixturePing(1, m.configured)
    m.bridgePingTask = pending
    dlg = {fixtureId:2, text:"", IsSameNode:FixtureSame, UnobserveField:FixtureUnobserve}
    m.bridgeDlg = dlg
    OnBridgeDlgButton({node:dlg, data:1, GetRoSGNode:FixtureSource, GetData:FixtureData})
    check_value("Disable retires pending probe", true, pending.control = "STOP" and m.bridgePingTask = invalid)
    OnBridgePingResult({node:pending, data:{ok:true, encoder:"fixture"}, GetRoSGNode:FixtureSource, GetData:FixtureData})
    check_value("Delayed result cannot revive disabled Bridge", "Puente PC desactivado.", m.status.text)
    m.configured = "fixture.invalid:8787"
    current = FixturePing(3, m.configured)
    m.bridgePingTask = current
    m.status.text = "pendiente"
    OnBridgePingResult({node:FixturePing(4,m.configured), data:{ok:false}, GetRoSGNode:FixtureSource, GetData:FixtureData})
    check_value("Wrong node cannot replace status", "pendiente", m.status.text)
    m.status.text = "pendiente"
    current.bridgeHost = "changed.invalid:8787"
    OnBridgePingResult({node:current, data:{ok:false}, GetRoSGNode:FixtureSource, GetData:FixtureData})
    check_value("Result for a retired host does not claim the active host", "pendiente", m.status.text)
    current = FixturePing(5, m.configured)
    m.bridgePingTask = current
    OnBridgePingResult({node:current, data:{ok:true, encoder:"fixture"}, GetRoSGNode:FixtureSource, GetData:FixtureData})
    check_value("Observed owner completes and retires exactly once", true, m.status.color = "0x34D399FF" and m.bridgePingTask = invalid)
    m.status.text = "conservado"
    OnBridgePingResult({node:current, data:{ok:false}, GetRoSGNode:FixtureSource, GetData:FixtureData})
    check_value("Duplicate callback cannot overwrite completed result", "conservado", m.status.text)
    print "FAILURES=";m.failures
end sub
