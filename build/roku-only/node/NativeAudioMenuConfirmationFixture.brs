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
end sub

function NativeAudioFixtureField(field as String) as Boolean
    return m.DoesExist(field)
end function
