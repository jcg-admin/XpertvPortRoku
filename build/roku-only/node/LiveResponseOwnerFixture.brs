function ReadNode() as Object
    return m.node
end function
function ReadPayload() as Dynamic
    return m.payload
end function
function SameNode(node as Object) as Boolean
    return m.identity = node.identity
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parsed = m.parsed + 1
    return data
end function
sub SaveCachedSlb(data as Object)
    m.saved = m.saved + 1
end sub
sub TryStartPlayback()
    m.starts = m.starts + 1
end sub
sub SetPlaybackUiState(state as String)
    m.ui = state
end sub
function RetryLiveLicenseFallback() as Boolean
    m.retries = m.retries + 1
    return m.retryAvailable
end function
function Event(node as Object, payload as Dynamic) as Object
    return {GetRoSGNode:ReadNode, GetData:ReadPayload, node:node, payload:payload}
end function
sub ResetResponse()
    m.parsed = 0
    m.saved = 0
    m.starts = 0
    m.retries = 0
    m.retryAvailable = true
    m.liveAddr = {name:"preserved"}
    m.slbData = {cdn_list:[], name:"preserved"}
    m.top.state = "buffering"
end sub
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.liveGen = 7
    m.top = {}
    m.licTask = {identity:"current-route", generation:7, isSameNode:SameNode}
    m.slbTask = {identity:"current-cache", generation:7, isSameNode:SameNode}
    oldRoute = {identity:"old-route", generation:7, isSameNode:SameNode}
    oldCache = {identity:"old-cache", generation:7, isSameNode:SameNode}
    route = {liveAddressList:[{name:"candidate", playCode:"synthetic-code", license:"synthetic-license"}]}
    cache = {cdn_list:[], name:"candidate"}
    ResetResponse()
    OnLicResp(Event(oldRoute, route))
    check_value("Retired route response cannot replace selection in same generation", true, m.parsed = 0 and m.starts = 0 and m.liveAddr.name = "preserved")
    ResetResponse()
    OnSlbResp(Event(oldCache, cache))
    check_value("Retired CDN response cannot save or start current playback", true, m.parsed = 0 and m.saved = 0 and m.starts = 0 and m.slbData.name = "preserved")
    ResetResponse()
    m.osdMode = "vod"
    OnLicResp(Event(m.licTask, route))
    check_value("Live route response cannot start playback in VOD", true, m.parsed = 0 and m.starts = 0 and m.liveAddr.name = "preserved")
    ResetResponse()
    OnSlbResp(Event(m.slbTask, cache))
    check_value("Live CDN response cannot update playback or cache in VOD", true, m.parsed = 0 and m.saved = 0 and m.starts = 0 and m.slbData.name = "preserved")
    ResetResponse()
    m.osdMode = "live"
    OnLicResp(Event(m.licTask, route))
    check_value("Current route response still advances playback", true, m.parsed = 1 and m.starts = 1 and m.liveAddr.name = "candidate")
    ResetResponse()
    OnSlbResp(Event(m.slbTask, cache))
    check_value("Current CDN response still saves cache and advances playback", true, m.saved = 1 and m.starts = 1 and m.slbData.name = "candidate")
    ResetResponse()
    OnLicResp(Event(m.licTask, invalid))
    check_value("Current invalid route still uses its existing fallback", true, m.retries = 1 and m.starts = 0 and m.top.state = "buffering")
    ResetResponse()
    m.licTask.generation = 6
    OnLicResp(Event(m.licTask, route))
    check_value("Matching node with retired generation cannot start playback", true, m.parsed = 0 and m.starts = 0)
    CheckUsableLicenseRoutes()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckUsableLicenseRoutes()
    m.licTask.generation = 7
    ResetResponse()
    OnLicResp(Event(m.licTask, {liveAddressList:[{playCode:"first"}, {license:"second"}]}))
    check_value("Incomplete live routes retry instead of consuming the CDN pair", true, m.retries = 1 and m.starts = 0 and m.liveAddr.name = "preserved")

    ResetResponse()
    blankPreferred = {name:"blank", playCode:"  ", license:"synthetic-license"}
    usable = {name:"usable", playCode:"synthetic-code", license:"synthetic-license"}
    OnLicResp(Event(m.licTask, {liveAddressList:[blankPreferred, usable]}))
    check_value("Blank live code does not hide a usable route", true, m.retries = 0 and m.starts = 1 and m.liveAddr.name = "usable")

    ResetResponse()
    invalidType = {name:"invalid", playCode:42, license:"synthetic-license"}
    OnLicResp(Event(m.licTask, {liveAddressList:[invalidType, usable]}))
    check_value("Nontext live code does not hide a usable route", true, m.retries = 0 and m.starts = 1 and m.liveAddr.name = "usable")
    CheckLicenseRouteShapes(usable)
end sub

sub CheckLicenseRouteShapes(usable as Object)
    ResetResponse()
    OnLicResp(Event(m.licTask, "invalid_payload"))
    check_value("Malformed live response uses the normal retry", true, m.retries = 1 and m.starts = 0)

    ResetResponse()
    m.retryAvailable = false
    OnLicResp(Event(m.licTask, {liveAddressList:"invalid_list"}))
    check_value("Exhausted live retry publishes the active generation error", true, m.retries = 1 and m.starts = 0 and m.top.state = "error" and m.top.stateGeneration = m.liveGen and m.ui = "error")

    ResetResponse()
    OnLicResp(Event(m.licTask, {liveAddressList:[invalid, "invalid_route", {playCode:"unusable", license:" "}, usable]}))
    check_value("Malformed entries and blank license cannot mask a usable route", true, m.retries = 0 and m.starts = 1 and m.liveAddr.name = "usable")
end sub
