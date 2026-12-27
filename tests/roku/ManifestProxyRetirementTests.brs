function SameManifestProxy(other as Object) as Boolean
    return m.key = other.key
end function
function ProxyOrigin() as Object
    return m.node
end function
function ProxyReadyValue() as Boolean
    return true
end function
sub ObserveManifestField(field as String, callback as String)
    m.attached.Push(field)
end sub
sub UnobserveManifestField(field as String)
    m.detached.Push(field)
    if m.scene.proxyTask = invalid then m.retiredBeforeDetach += 1
    m.scene.notifyReady({node:m, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
end sub
function CreateProxyFixture() as Object
    return {key:"B", IsSameNode:SameManifestProxy, ObserveField:ObserveManifestField, attached:[]}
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
    print "FAILURES=";m.failures
end sub
