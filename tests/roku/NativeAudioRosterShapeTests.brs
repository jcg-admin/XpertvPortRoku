function LangName(code as String) as String
    return code
end function
function SingleLangName(code as String) as String
    return code
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.video = { HasField: HasVideoField, content:{}, audioTrack:"english" }
    m.vodVariantIdx = 0
    m.vodVariants = [{audioInfo:"eng,por,es-MX"}]
    eng = {Track:"english", Language:"eng"}
    lat = {Track:"latin", Language:"es-MX", Name:{metadata:"unknown"}}
    m.video.availableAudioTracks = [eng, {Track:{invalidId:12}, Language:"spa"}, lat]
    AutoSelectSpanishAudio()
    check_value("Malformed native evidence cannot hide the valid Spanish track", "latin", m.video.audioTrack)
    check_value("The valid Spanish track settles the preference", true, m.autoAudioPicked)

    m.autoAudioPicked = false
    m.video.audioTrack = "english"
    m.video.availableAudioTracks = [eng, invalid, {Track:"unknown", Language:"und"}]
    AutoSelectSpanishAudio()
    check_value("An incomplete roster cannot authorize ordinal language fallback", "english", m.video.audioTrack)
    check_value("Incomplete roster leaves later valid preference possible", false, m.autoAudioPicked)

    m.osdMode = "live"
    m.video.availableAudioTracks = [eng, lat, {Track:{invalidId:12}}]
    rows = GetAudioChoices()
    check_value("Audio menu ignores unusable identities", 2, rows.Count())
    check_value("Valid audio label and identity survive malformed optional metadata", "es-MX:latin", rows[1].label + ":" + rows[1].trackId)
    m.video.availableAudioTracks = {}
    AutoSelectSpanishAudio()
    check_value("A non-list roster keeps the default row", "none", GetAudioChoices()[0].kind)
    print "FAILURES="; m.failures.ToStr()
end sub
