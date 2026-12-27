function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function EventOwner() as Object
    return m.node
end function
function EventUrl() as String
    return m.url
end function
function SameProbe(other as Object) as Boolean
    return m.tag = other.tag
end function
sub SetPlaybackUiState(state as String)
    m.lastUiState = state
end sub
sub LaunchVodStream(url as String, headers as Dynamic, fmt as String)
    m.launches.Push(url + ":" + headers.fixture + ":" + fmt)
end sub
sub Main()
    m.failures = 0
    m.top = {}
    m.launches = []
    m.vodGen = 13
    m.vodProbeAttempt = 7
    m.vodVariantIdx = 0
    m.vodVariants = [{format:"mp4"}]
    m.vodUrls = ["fixture-probed", "fixture-direct"]
    m.vodUrlHeaders = [{fixture:"probe-context"}, {fixture:"direct-context"}]
    m.vodHeaders = {fixture:"fallback"}
    owner = {generation:13, attempt:7, selectedIndex:0, tag:"owned", IsSameNode:SameProbe}
    m.probeTask = owner
    PlayVodUrlAt(1)
    check_value("A direct launch retires the pending host probe", true, m.probeTask = invalid and owner.control = "STOP")
    OnVodHostPicked({node:owner,url:"fixture-probed",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("The pending probe cannot replace an explicit direct launch", 1, m.launches.Count())
    check_value("Direct launch uses the requested route context", "fixture-direct:direct-context:mp4", m.launches[0])
    if CheckVodProbeStartup() then CheckVodHostObservation()
    print "FAILURES="; m.failures.ToStr()
end sub

function MakeVodProbeFixture() as Object
    return m.nextProbe
end function
function ObserveVodHost(field as String, callback as String) as Boolean
    return field = "okUrl" and callback = "OnVodHostPicked" and m.observationAccepted
end function
sub CheckVodHostObservation()
    m.vodVariants = [{format:"mp4",urls:["synthetic"],headers:{},duration:120}]
    m.top.state = "loading"
    m.lastUiState = "loading"
    prior = {control:"RUN"}
    m.probeTask = prior
    rejected = {ObserveField:ObserveVodHost, observationAccepted:false}
    m.nextProbe = rejected
    PlayVodUrl()
    check_value("Unobserved host probe is not installed or started", true, prior.control = "STOP" and m.probeTask = invalid and rejected.control <> "RUN")
    check_value("Probe startup failure exposes an error instead of waiting for a result", true, m.top.state = "error" and m.lastUiState = "error")
    accepted = {ObserveField:ObserveVodHost, observationAccepted:true, IsSameNode:SameProbe, tag:"next"}
    m.nextProbe = accepted
    PlayVodUrl()
    check_value("An observed probe keeps its route and ownership", true, accepted.control = "RUN" and accepted.IsSameNode(m.probeTask) and accepted.generation = m.vodGen and accepted.urls[0] = "synthetic")
end sub
