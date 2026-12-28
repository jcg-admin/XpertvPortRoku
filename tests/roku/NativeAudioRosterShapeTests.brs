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
    if CheckNumericAudioIdentity()
        m.video.availableAudioTracks = [{Track:7,Language:"es"},eng]
        m.video.audioTrack = "english"
        m.video.currentAudioTrack = 7
        rows = GetAudioChoices()
        check_value("A numeric effective track highlights its actual row instead of the requested one", true, rows[0].trackId = "7" and rows[0].active and not rows[1].active)
        m.video.currentAudioTrack = {Track:7}
        check_value("The equivalent track object still resolves to the same native ID", "7", ResolveEffectiveNativeAudioTrack(m.video))
        m.video.currentAudioTrack = true
        check_value("A malformed effective scalar retains the last requested identity", "english", ResolveEffectiveNativeAudioTrack(m.video))
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
