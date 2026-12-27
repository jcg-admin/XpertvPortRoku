function ReadHandoffNode() as Object
    return m.node
end function
function ReadHandoffPayload() as Dynamic
    return m.payload
end function
function SameHandoffNode(node as Object) as Boolean
    return m.identity = node.identity
end function
sub DropHandoffObserver(field as String)
    m.removed.Push(field)
end sub
function HandoffTask(identity as String) as Object
    return { identity:identity, generation:7, isSameNode:SameHandoffNode, removed:[], UnobserveField:DropHandoffObserver, control:"RUN" }
end function
function HandoffEvent(node as Object, payload = invalid as Dynamic) as Object
    return { GetRoSGNode:ReadHandoffNode, GetData:ReadHandoffPayload, node:node, payload:payload }
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    return data
end function
sub SaveCachedSlb(data as Object)
    m.saved = m.saved + 1
end sub
sub SetPlaybackUiState(state as String)
    m.ui = state
end sub
function RetryLiveLicenseFallback() as Boolean
    m.retries = m.retries + 1
    return true
end function
function BuildStreamRequests(slb as Object, address as Object) as Object
    m.builds = m.builds + 1
    return [
        { url:address.name, headers:{ item:slb.name } }
        { url:"alternate", headers:{ item:"alternate-header" } }
    ]
end function
sub StartLive(url as String, headers as Object, urls as Object, backupHeaders as Object)
    m.starts = m.starts + 1
    m.top.state = "playing"
    m.launch = { url:url, header:headers.item }
    m.handoffRevoked = m.licTask = invalid and m.slbTask = invalid
end sub
sub ResetHandoff()
    m.osdMode = "live"
    m.liveGen = 7
    m.top = { state:"loading" }
    m.slbTask = HandoffTask("slb")
    m.licTask = HandoffTask("license")
    m.slbData = invalid
    m.liveAddr = invalid
    m.starts = 0
    m.builds = 0
    m.saved = 0
    m.retries = 0
end sub
sub Main()
    m.failures = 0
    ResetHandoff()
    slb = m.slbTask
    lic = m.licTask
    address = { liveAddressList:[{ name:"primary", playCode:"synthetic", license:"synthetic" }] }
    cache = { cdn_list:[], name:"primary-header" }
    OnLicResp(HandoffEvent(lic, address))
    check_value("License alone waits for CDN", true, m.starts = 0 and m.builds = 0)
    OnSlbResp(HandoffEvent(slb, cache))
    check_value("Pair launches with selected URL and header once", true, m.starts = 1 and m.launch.url = "primary" and m.launch.header = "primary-header")
    check_value("Alternate keeps matching transport headers", true, m.liveBackupUrls[0] = "alternate" and m.liveBackupHeaders[0].item = "alternate-header")
    check_value("Handoff revokes both tasks and detaches observers", true, m.handoffRevoked and slb.removed.Count() = 2 and lic.removed.Count() = 2 and slb.control = "STOP" and lic.control = "STOP")
    OnLicResp(HandoffEvent(lic, address))
    OnSlbResp(HandoffEvent(slb, cache))
    check_value("Duplicate responses cannot rebuild or relaunch", true, m.starts = 1 and m.builds = 1 and m.saved = 1)
    OnStreamError(HandoffEvent(lic))
    check_value("Late license error cannot request fallback", 0, m.retries)
    OnStreamError(HandoffEvent(slb))
    check_value("Late CDN error cannot replace playback state", "playing", m.top.state)
    ResetHandoff()
    m.slbTask = invalid
    m.slbData = cache
    OnLicResp(HandoffEvent(m.licTask, address))
    check_value("Cached CDN still needs only the active license", true, m.starts = 1 and m.builds = 1 and m.saved = 0)
    print "FAILURES="; m.failures.ToStr()
end sub
