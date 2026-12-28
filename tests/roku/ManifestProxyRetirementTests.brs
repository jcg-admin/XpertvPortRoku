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
    return field <> m.rejected
end function
sub UnobserveManifestField(field as String)
    m.detached.Push(field)
    if m.scene.proxyTask = invalid then m.retiredBeforeDetach += 1
    m.scene.notifyReady({node:m, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
end sub
function CreateProxyFixture() as Object
    m.created = m.created + 1
    return {key:m.created.ToStr(), rejected:m.rejectNextObserver, IsSameNode:SameManifestProxy, ObserveField:ObserveManifestField, attached:[], UnobserveField:UnobserveManifestField, scene:m, detached:[], retiredBeforeDetach:0}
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
    if CheckInterruptedSourceSwitch()
        interrupted = m.proxyTask
        interrupted.coldNativeRequest = {url:"https://old.invalid/alternate", headers:{label:"old-alternate"}}
        m.liveGen = m.liveGen + 1
        m.liveBackupUrls = ["https://new.invalid/alternate"]
        m.liveBackupHeaders = [{label:"new-alternate"}]
        m.rejectNextObserver = "error"
        callsBeforeSwitch = m.plays.Count()
        StartLive("https://new.invalid/media", {label:"new"})
        OnProxyError({node:interrupted, GetRoSGNode:ProxyOrigin})
        check_value("Interrupted source is stopped and only new native source opens", true, interrupted.control = "STOP" and m.proxyTask = invalid and m.plays.Count() = callsBeforeSwitch + 1)
        check_value("Rejected new proxy keeps its new native URL and header together", true, m.plays[callsBeforeSwitch].url = "https://new.invalid/media" and m.plays[callsBeforeSwitch].label = "new")
        check_value("An old pending handoff cannot spend the new source queue", true, m.liveBackupUrls.Count() = 1 and m.liveBackupUrls[0] = "https://new.invalid/alternate" and m.liveBackupHeaders[0].label = "new-alternate")
        m.rejectNextObserver = invalid
        m.liveGen = m.liveGen + 1
        StartLive("https://new.invalid/restored", {label:"restored"})
        OnProxyError({node:interrupted, GetRoSGNode:ProxyOrigin})
        OnProxyReady({node:m.proxyTask, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue})
        check_value("A restored source can open its own observed proxy", true, m.proxyTask.control = "RUN" and m.plays.Count() = callsBeforeSwitch + 2 and m.plays[callsBeforeSwitch + 1].label = "restored")
    end if
    if CheckColdHeaderPair() then VerifyColdHeaderPair()
    if CheckReadyAfterError() then VerifyQueuedReadyAfterError()
    print "FAILURES=";m.failures
end sub

sub VerifyColdHeaderPair()
    for each equal in [false,true]
        owner = CreateProxyFixture()
        owner.generation = m.liveGen
        owner.coldNativeRequest = {url:"fixture-alternate", headers:{label:"handoff"}}
        m.proxyTask = owner
        m.liveBackupUrls = ["fixture-alternate"]
        queued = "distinct"
        if equal then queued = "handoff"
        m.liveBackupHeaders = [{label:queued}]
        calls = m.plays.Count()
        OnProxyError({node:owner, GetRoSGNode:ProxyOrigin})
        expected = 1
        if equal then expected = 0
        check_value("Only the exact cold handoff pair leaves the recovery queue", true, m.liveBackupUrls.Count() = expected and m.liveBackupHeaders.Count() = expected and m.plays.Count() = calls + 1 and m.plays[calls].label = "handoff" and owner.control = "STOP")
    end for
end sub

sub VerifyQueuedReadyAfterError()
    StartLive("fixture-source", {label:"current"})
    current = m.proxyTask
    before = m.plays.Count()
    current.error = "master_playlist_requires_native"
    queued = {node:current, GetRoSGNode:ProxyOrigin, GetData:ProxyReadyValue}
    OnProxyReady(queued)
    check_value("Queued readiness cannot open an already failed owned proxy", true, m.plays.Count() = before and m.liveProxyOpened <> true)
    OnProxyError(queued)
    check_value("The owned failure still offers the current direct route once", true, m.plays.Count() = before + 1 and m.plays[m.plays.Count() - 1].url = "fixture-source" and m.proxyTask = invalid)
    OnProxyReady(queued)
    check_value("Readiness remains retired after the native handoff", true, m.plays[m.plays.Count() - 1].url = "fixture-source" and current.control = "STOP")
end sub
