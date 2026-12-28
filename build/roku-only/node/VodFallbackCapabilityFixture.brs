function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub RetireVodSelection()
end sub
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
end sub
sub SetPlaybackUiState(value as String)
end sub
function PcBridge_LoadHost() as String
    return SafeStr(m.syntheticHost)
end function
sub TryStartVodViaBridge(variant as Object)
    m.helperCalls = m.helperCalls + 1
end sub
sub PlayVodUrl()
    m.launched = m.vodVariantIdx
    m.launches = m.launches + 1
end sub
function TimerOwner() as Object
    return m.node
end function
sub ResetFixture(variants as Object)
    m.vodVariants = variants
    m.vodVariantIdx = 0
    if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = invalid
    m.launched = -1
    m.launches = 0
end sub
sub Init()
    m.failures = 0
    m.top.AddField("lastErrorCode", "integer", false)
    m.top.AddField("lastErrorMessage", "string", false)
    m.top.AddField("lastErrorDetail", "string", false)
    m.hardwareInfo = {av1:false, avc:true, mpeg2:false}
    m.bridgeUsed = false
    ResetFixture([{codec:"H.264/AVC"}, {codec:"AV1"}, {codec:"H.264/AVC"}])
    result = TryNextVodVariant("format")
    check_value("Known unsupported AV1 is skipped for compatible AVC", 2, m.vodVariantIdx)
    OnVodFallbackTimer({node:m.vodFallbackTimer, GetRoSGNode:TimerOwner})
    check_value("Current fallback timer launches the selected AVC", 2, m.launched)
    ResetFixture([{codec:"H.264/AVC"}, {codec:"MPEG-2"}])
    result = TryNextVodVariant("hosts_agotados")
    check_value("Unsupported-only remainder does not schedule direct playback", false, result)
    ResetFixture([{codec:"H.264/AVC"}, {codec:""}, {codec:"H.264/AVC"}])
    result = TryNextVodVariant("format")
    check_value("Unclassified variant remains eligible", 1, m.vodVariantIdx)
    m.hardwareInfo = {avc:true}
    ResetFixture([{codec:"H.264/AVC"}, {codec:"AV1"}])
    result = TryNextVodVariant("format")
    check_value("Missing hardware probe evidence does not reject explicit codec", true, result)
    check_value("Unknown capability retains original candidate order", 1, m.vodVariantIdx)
    first = m.vodFallbackTimer
    ResetFixture([{codec:"H.264/AVC"}, {codec:"AV1"}])
    scheduled = TryNextVodVariant("format")
    current = m.vodFallbackTimer
    check_value("Replacement timer keeps the same fallback index and interval", true, scheduled and m.vodVariantIdx = 1 and first.duration = current.duration)
    OnVodFallbackTimer({node:first, GetRoSGNode:TimerOwner})
    check_value("Retired timer cannot consume an identical replacement", true, m.launches = 0 and current.IsSameNode(m.vodFallbackTimer))
    OnVodFallbackTimer({node:current, GetRoSGNode:TimerOwner})
    check_value("Current timer consumes its owner and schedules one launch", true, m.launches = 1 and m.launched = 1 and m.vodFallbackTimer = invalid)
    OnVodFallbackTimer({node:current, GetRoSGNode:TimerOwner})
    check_value("Duplicate completed timer cannot launch again", 1, m.launches)
    ResetFixture([{codec:"H.264/AVC"}])
    m.bestBridgeVariant = m.vodVariants[0]
    m.syntheticHost = "optional-helper"
    m.helperCalls = 0
    result = TryNextVodVariant("hosts_agotados")
    check_value("Origin exhaustion is not evidence for transcoding", true, result = false and m.helperCalls = 0)
    m.helperCalls = 0
    result = TryNextVodVariant("format")
    check_value("Format failure retains explicitly configured helper fallback", true, result and m.helperCalls = 1)
    m.helperCalls = 0
    m.syntheticHost = ""
    result = TryNextVodVariant("format")
    check_value("Format failure without helper ends without session", true, result = false and m.helperCalls = 0)
    if CheckFallbackObserver() then CheckRejectedFallbackObservation()
    if CheckFallbackEvidence() then CheckOwnedFallbackEvidence()
    if CheckWatchdogFallback() then CheckRealWatchdogFallback()
    print "FAILURES="; m.failures.ToStr()
end sub

function MakeFallbackFixtureTimer() as Object
    if m.refuseTimerObservation = true then return {ObserveField:RejectFallbackObserver}
    return CreateObject("roSGNode", "Timer")
end function

function RejectFallbackObserver(field as String, callback as String) as Boolean
    return false
end function

sub CheckRejectedFallbackObservation()
    ResetFixture([{codec:"H.264/AVC"}, {codec:"H.264/AVC"}])
    m.refuseTimerObservation = true
    scheduled = TryNextVodVariant("format")
    check_value("Rejected observation does not claim a scheduled retry", false, scheduled)
    check_value("Rejected observation leaves selection and task ownership unchanged", true, m.vodVariantIdx = 0 and m.vodFallbackTimer = invalid)
    ResetFixture([{codec:"H.264/AVC"}, {codec:"H.264/AVC"}])
    m.refuseTimerObservation = false
    scheduled = TryNextVodVariant("format")
    check_value("A usable timer still owns the alternative", true, scheduled and m.vodVariantIdx = 1 and m.vodFallbackTimer <> invalid)
end sub

sub CheckOwnedFallbackEvidence()
    m.syntheticHost = ""
    ResetFixture([{codec:"H.264/AVC"}])
    m.top.lastErrorCode = -200
    m.top.lastErrorMessage = "synthetic decoder failure"
    m.top.lastErrorDetail = "synthetic rejected source"
    scheduled = TryNextVodVariant("format")
    check_value("Exhausted options keep terminal error evidence", true, not scheduled and m.top.lastErrorCode = -200 and m.top.lastErrorDetail <> "")

    ResetFixture([{codec:"H.264/AVC"}, {codec:"H.264/AVC"}])
    m.refuseTimerObservation = true
    scheduled = TryNextVodVariant("format")
    check_value("An unarmed fallback does not erase the error", true, not scheduled and m.top.lastErrorCode = -200 and m.top.lastErrorMessage <> "")

    m.refuseTimerObservation = false
    scheduled = TryNextVodVariant("format")
    check_value("An admitted alternative starts with no inherited error", true, scheduled and m.top.lastErrorCode = 0 and m.top.lastErrorMessage = "" and m.top.lastErrorDetail = "")
    owner = m.vodFallbackTimer
    OnVodFallbackTimer({node:owner, GetRoSGNode:TimerOwner})
    check_value("The new owner still launches the alternative once", true, m.launches = 1 and m.launched = 1)
end sub


sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub StopPcBridge()
end sub
sub FailVodPortalSelection(timedOut as Boolean)
end sub
sub FallBackFromTsProxy(url as String, headers as Dynamic)
end sub
sub CheckRealWatchdogFallback()
    ResetFixture([{codec:"H.264/AVC"}, {codec:"AV1"}, {codec:"H.264/AVC"}])
    m.hardwareInfo = {av1:false, avc:true}
    m.osdMode = "vod"
    m.vodGen = 3
    m.audioMenuPlaybackSerial = 5
    m.video = {position:0, state:"playing", content:{}, control:"play"}
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.playingVod = true
    m.bridgeUsed = false
    m.playingBridge = false
    m.syntheticHost = "fixture-helper-is-available"
    m.helperCalls = 0
    timer = CreateObject("roSGNode", "Timer")
    timer.AddField("vodGeneration", "integer", false)
    timer.AddField("playbackAttempt", "integer", false)
    timer.AddField("watchKind", "string", false)
    timer.vodGeneration = 3
    timer.playbackAttempt = 5
    timer.watchKind = "startup"
    m.vodWatchTimer = timer
    event = {node:timer, GetRoSGNode:TimerOwner}
    OnVodWatchdog(event)
    nextOwner = m.vodFallbackTimer
    check_value("Watchdog uses real selection and skips a rejected variant", true, nextOwner <> invalid and m.vodVariantIdx = 2 and m.helperCalls = 0)
    check_value("The timed out video is stopped after source ownership is retired", true, m.video.content = invalid and m.video.control = "stop" and m.vodSourceInstalled = false and m.vodPlaybackState = "PLAYBACK_LOADING")
    OnVodWatchdog(event)
    OnVodFallbackTimer({node:nextOwner, GetRoSGNode:TimerOwner})
    check_value("Exactly one admitted direct route launches after repeated expiry", true, m.launches = 1 and m.launched = 2)
    OnVodFallbackTimer({node:nextOwner, GetRoSGNode:TimerOwner})
    check_value("A completed handoff cannot launch again or involve Bridge", true, m.launches = 1 and m.helperCalls = 0)
end sub
