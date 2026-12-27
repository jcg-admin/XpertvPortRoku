function SameManifestProxy(other as Object) as Boolean
    return m.key = other.key
end function
function ProxyOrigin() as Object
    return m.node
end function
function ProxyReadyValue() as Boolean
    return true
end function
function ObserveManifestField(field as String, callback as String) as Boolean
    m.attached.Push(field)
    return true
end function
sub UnobserveManifestField(field as String)
    m.detached.Push(field)
    if m.scene.proxyTask = invalid then m.retiredBeforeDetach += 1
    m.scene.notifyReady({node:m, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
end sub
function CreateProxyFixture() as Object
    m.created = m.created + 1
    return {key:m.created.ToStr(), IsSameNode:SameManifestProxy, ObserveField:ObserveManifestField, attached:[], UnobserveField:UnobserveManifestField, scene:m, detached:[], retiredBeforeDetach:0}
end function
function PROXY_PORT() as Integer
    return 8765
end function
sub PlayUrl(url as String, headers as Object)
    m.plays.Push({url:url, label:headers.label})
end sub
sub Main()
    m.failures = 0
    m.plays = []
    m.created = 0
    m.liveGen = 31
    m.lastDirectUrl = "fixture-a"
    m.streamHeaders = {label:"A"}
    m.notifyReady = OnProxyReady
    oldTask = {key:"A", generation:31, IsSameNode:SameManifestProxy, UnobserveField:UnobserveManifestField,
        scene:m, detached:[], retiredBeforeDetach:0, control:"RUN"}
    m.proxyTask = oldTask
    StartLive("fixture-b", {label:"B"})
    check_value("Remove both retirement observers", "ready,error", oldTask.detached.Join(","))
    check_value("Observer removal never sees the retired task as current", 2, oldTask.retiredBeforeDetach)
    check_value("Old proxy stops and new proxy observes both fields", true, oldTask.control = "STOP" and m.proxyTask.control = "RUN" and m.proxyTask.attached.Count() = 2)
    OnProxyReady({node:oldTask, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
    check_value("Old readiness never launches the new attempt", 0, m.plays.Count())
    OnProxyReady({node:m.proxyTask, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
    check_value("The new owner plays with its own context", true, m.plays.Count() = 1 and m.plays[0].label = "B")
    newTask = m.proxyTask
    ready = {node:newTask, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue}
    OnProxyReady(ready)
    check_value("Duplicate readiness cannot relaunch the same proxy", 1, m.plays.Count())
    callsBeforeError = m.plays.Count()
    OnProxyError({node:newTask, GetRoSGNode:ProxyOrigin})
    check_value("Owned error still opens direct playback once", true, m.plays.Count() = callsBeforeError + 1 and m.plays[m.plays.Count() - 1].url = "fixture-b" and m.plays[m.plays.Count() - 1].label = "B")
    check_value("Owned error retires the proxy and both observers", true, newTask.control = "STOP" and m.proxyTask = invalid and newTask.detached.Join(",") = "ready,error")
    OnProxyReady(ready)
    check_value("Retired readiness cannot reopen loopback", callsBeforeError + 1, m.plays.Count())
    StartLive("fixture-c", {label:"C"})
    OnProxyReady(ready)
    OnProxyError({node:newTask, GetRoSGNode:ProxyOrigin})
    OnProxyReady({node:m.proxyTask, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
    check_value("The replacement still opens loopback with its own headers", true, m.plays.Count() = callsBeforeError + 2 and m.plays[m.plays.Count() - 1].label = "C")
    print "FAILURES=";m.failures
end sub
