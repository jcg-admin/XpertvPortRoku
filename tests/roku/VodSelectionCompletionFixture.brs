function v4a21() as Dynamic
    return m.fixtureConfig
end function

function HostOf(address as String) as String
    return address
end function

function ReadVideoBridgeHost() as String
    return ""
end function

function Hardware_CodecSupported(info as Dynamic, codec as String) as Boolean
    return true
end function

function v4a28(template as String, values as Object) as String
    return m.fixtureUrl
end function

function StreamFormatForUrl(url as String) as String
    return "mp4"
end function

function StreamHeaders(config as Object, auth as Dynamic, license as Dynamic) as Object
    return {}
end function

function VodVariantScore(variant as Object, info as Dynamic, penalty as Integer) as Integer
    return penalty
end function

sub TryStartVodViaBridge(variant as Object)
    m.bridgeRequests = m.bridgeRequests + 1
end sub

sub PlayVodUrl()
    m.playRequests = m.playRequests + 1
    m.video.content = {url:m.vodVariants[0].urls[0]}
    ArmVodWatchdog("startup")
end sub

sub PrepareSelectionCompletion()
    m.top = {state:"loading"}
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.projectedState = "loading"
    m.playingVod = false
    m.vodWatchdogEnabled = true
    m.vodGen = 15
    m.audioMenuPlaybackSerial = 1
    m.timerSerial = 0
    m.video = {content:invalid}
    m.vodWatchTimer = invalid
    m.vodLicense = {variants:[{codec:"avc", mediaCode:"fixture", videoFormat:"mp4"}], subs:[], duration:30}
    m.fixtureConfig = {vodUrl:"http://media.invalid/item_media.ts"}
    m.fixtureUrl = "http://media.invalid/item.mp4"
    m.slbDataVod = {cdn_list:[{tag:"vod", main_addr:"media.invalid", url_list:[{url:"synthetic"}]}]}
    m.slbCacheData = m.slbDataVod
    m.slbTask = PortalTask("")
    ArmVodWatchdog("portal")
    ' Ambas respuestas ya se consumieron antes de decidir el origen.
    m.slbTask = invalid
    m.licTask = invalid
    m.playRequests = 0
    m.bridgeRequests = 0
end sub

function RejectedBeforeVideo() as Boolean
    return m.vodPlaybackState = "PLAYBACK_FAILED" and m.top.state = "error" and m.projectedState = "error" and m.vodWatchTimer = invalid and m.vodLicense = invalid and m.playRequests = 0 and m.bridgeRequests = 0
end function

sub RunSelectionCompletionCases()
    PrepareSelectionCompletion()
    m.fixtureConfig = invalid
    TryStartVod()
    check_value("Missing source configuration completes startup as failed", true, RejectedBeforeVideo())
    PrepareSelectionCompletion()
    m.slbDataVod = {cdn_list:[]}
    TryStartVod()
    check_value("Empty CDN result completes startup and invalidates cache", true, RejectedBeforeVideo() and m.slbCacheData = invalid)
    PrepareSelectionCompletion()
    m.fixtureUrl = ""
    TryStartVod()
    check_value("A resolved license without a source does not leave startup active", true, RejectedBeforeVideo())

    PrepareSelectionCompletion()
    portalDeadline = m.vodWatchTimer
    TryStartVod()
    startupDeadline = m.vodWatchTimer
    check_value("An admitted source replaces the Portal deadline with a Video deadline", true, m.playRequests = 1 and m.bridgeRequests = 0 and portalDeadline.control = "stop" and startupDeadline.watchKind = "startup")
    DeliverDeadline(portalDeadline)
    check_value("Late Portal notification cannot clear the Video deadline", true, startupDeadline.IsSameNode(m.vodWatchTimer) and m.projectedState = "loading" and m.top.lastErrorDetail = invalid)
end sub
