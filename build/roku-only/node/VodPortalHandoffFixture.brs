function ReadVodPortalNode() as Object
    return m.node
end function
function ReadVodPortalPayload() as Dynamic
    return m.payload
end function
function MatchVodPortalTask(other as Object) as Boolean
    return m.key = other.key
end function
sub DropVodPortalObserver(field as String)
    m.removed.Push(field)
end sub
function VodPortalTask(key as String) as Object
    return { key:key, generation:7, IsSameNode:MatchVodPortalTask, UnobserveField:DropVodPortalObserver, removed:[] }
end function
function VodPortalNotice(node as Object, payload = invalid as Dynamic) as Object
    return { node:node, payload:payload, GetRoSGNode:ReadVodPortalNode, GetData:ReadVodPortalPayload }
end function
function Api_ParseOp(value as Dynamic) as Dynamic
    return value
end function
function ExtractVodLicense(value as Dynamic) as Dynamic
    return value
end function
function ReadVideoBridgeHost() as String
    return ""
end function
sub SaveCachedSlb(value as Object)
    m.saved = m.saved + 1
end sub
sub SetPlaybackUiState(state as String)
    m.ui = state
end sub
sub ResetVodPortal()
    m.top = { state:"loading" }
    m.osdMode = "vod"
    m.vodGen = 7
    m.licTask = VodPortalTask("license")
    m.slbTask = VodPortalTask("cdn")
    m.hardwareInfo = { avc:true }
    m.slbDataVod = invalid
    m.vodLicense = invalid
    m.vodVariants = []
    m.saved = 0
    m.directCalls = 0
end sub
sub Main()
    m.failures = 0
    selection = Variant("H.264/AVC")
    license = { variants:[selection], subs:[], duration:90 }
    route = { cdn_list:[] }
    ResetVodPortal()
    lic = m.licTask
    slb = m.slbTask
    OnVodLicResp(VodPortalNotice(lic, license))
    deadline = {watchKind:"portal", control:"start", UnobserveField:DropVodPortalObserver, removed:[]}
    m.vodWatchTimer = deadline
    check_value("License alone leaves the pending deadline in place", true, m.directCalls = 0 and deadline.control = "start")
    OnVodSlbResp(VodPortalNotice(slb, route))
    check_value("Valid pair retires its deadline and produces a playable route", true, m.vodWatchTimer = invalid and deadline.control = "stop" and m.directCalls = 1 and m.vodVariants[0].format = "mp4")
    check_value("Consumed producers detach and cannot keep ownership", true, m.licTask = invalid and m.slbTask = invalid and lic.removed.Count() = 2 and slb.removed.Count() = 2)
    OnVodLicResp(VodPortalNotice(lic, license))
    check_value("Repeated license cannot probe again", 1, m.directCalls)
    m.top.state = "playing"
    OnVodStreamError(VodPortalNotice(lic))
    check_value("Retired same-generation errors cannot fail active playback", "playing", m.top.state)
    ResetVodPortal()
    oldLicense = VodPortalTask("retired-license")
    OnVodLicResp(VodPortalNotice(oldLicense, license))
    OnVodSlbResp(VodPortalNotice(m.slbTask, route))
    check_value("Same generation is not authority for an obsolete license", 0, m.directCalls)
    OnVodLicResp(VodPortalNotice(m.licTask, license))
    check_value("CDN before the current license still opens the route", true, m.directCalls > 0)
    ResetVodPortal()
    OnVodStreamError(VodPortalNotice(m.licTask))
    check_value("Current owned failure still surfaces the error", "error", m.top.state)
    ResetVodPortal()
    slb = m.slbTask
    OnVodSlbResp(VodPortalNotice(slb, route))
    OnVodSlbResp(VodPortalNotice(slb, route))
    check_value("Repeated CDN while waiting cannot rewrite cache", true, m.saved = 1 and m.directCalls = 0)
    ResetVodPortal()
    lic = m.licTask
    slb = m.slbTask
    OnVodStreamError(VodPortalNotice(lic))
    OnVodSlbResp(VodPortalNotice(slb, route))
    OnVodLicResp(VodPortalNotice(lic, license))
    check_value("Terminal error revokes both producers before late success", true, m.directCalls = 0 and m.saved = 0)
    print "FAILURES=";m.failures
end sub
