function VodMenuSourcePending() as Boolean
    return false
end function

function GetActiveAudioTrackId() as String
    return ResolveEffectiveNativeAudioTrack(m.video)
end function

function LangName(code as String) as String
    return code
end function

sub CheckMenuConfirmation()
    m.osdMode = "vod"
    m.probeTask = invalid
    m.video = {HasField:NativeAudioFixtureField, audioTrack:"eng", currentAudioTrack:invalid}
    m.video.availableAudioTracks = [{Track:"original",Language:"spa"},{Track:"eng",Language:"eng"}]
    rows = GetAudioChoices()
    check_value("VOD with requested ID only does not mark either native row active", true, rows.Count() = 2 and not rows[0].active and not rows[1].active)
    m.video.audioTrack = ""
    rows = GetAudioChoices()
    check_value("VOD with no audio evidence does not mark the first row active", true, not rows[0].active and not rows[1].active)
    m.video.currentAudioTrack = "eng"
    rows = GetAudioChoices()
    check_value("VOD marks only the observed native track", true, not rows[0].active and rows[1].active)
    m.osdMode = "live"
    m.video.currentAudioTrack = invalid
    m.video.audioTrack = "eng"
    rows = GetAudioChoices()
    check_value("Live preserves its legacy selected-track fallback", true, not rows[0].active and rows[1].active)
    if CheckAudioRoutes() then CheckOwnedAudioRouteInventory()
end sub

function NativeAudioFixtureField(field as String) as Boolean
    return m.DoesExist(field)
end function

sub CheckOwnedAudioRouteInventory()
    m.osdMode = "vod"
    m.video = {HasField:NativeAudioFixtureField, audioTrack:"", currentAudioTrack:invalid, availableAudioTracks:[]}
    m.vodVariants = [{mediaCode:"720",audioInfo:"spa,eng"}, {mediaCode:"480",audioInfo:"spa,eng"}, {mediaCode:"1080",audioInfo:"spa,eng"}]
    m.vodVariantIdx = 0
    rows = GetAudioChoices()
    check_value("Aggregate variant languages do not fabricate audio choices", true, rows.Count() = 1 and rows[0].kind = "none")
    m.tsSelectable = true
    rows = GetAudioChoices()
    check_value("TS without a detected roster does not expose ordinal language rows", true, rows.Count() = 1 and rows[0].kind = "none")

    m.manualAudioSet = false
    m.routeWrites = 0
    ApplyAudioChoice({kind:"variant",varIdx:1,label:"English"})
    check_value("A stale audio variant cannot switch video quality", true, m.vodVariantIdx = 0 and m.routeWrites = 0 and not m.manualAudioSet)
    m.vodVariantIdx = 0
    m.routeWrites = 0
    m.manualAudioSet = false
    ApplyAudioChoice({kind:"tsidx",idx:0,label:"English"})
    check_value("An undetected TS choice cannot start a route", true, m.routeWrites = 0 and not m.manualAudioSet)

    m.tsActiveAudioIdx = 0
    m.tsAudioTracks = [{idx:0,lang:"spa"},{idx:1,lang:"eng"}]
    rows = GetAudioChoices()
    check_value("The observed TS roster still exposes real track choices", true, rows.Count() = 2 and rows[0].kind = "tsidx" and rows[0].active and rows[1].idx = 1)
    m.routeWrites = 0
    ApplyAudioChoice(rows[1])
    check_value("Selecting an observed TS row preserves the video variant", true, m.routeWrites = 1 and m.vodTargetAudioIdx = 1 and m.vodVariantIdx = 0)
end sub

function VodVariantAudioTokens() as Object
    return ["spa","eng"]
end function
function VodVariantLabel(variant as Object) as String
    return "Español · English · " + variant.mediaCode + "p"
end function
function SingleLangName(value as String) as String
    return value
end function
function CurPos() as Integer
    return 4
end function
sub PlayVodUrlAt(index as Dynamic)
    m.routeWrites++
end sub
sub SwitchVodVariantByIndex(index as Integer, label as Dynamic)
    m.routeWrites++
    m.vodVariantIdx = index
end sub
