function HasVideoField(field as String) as Boolean
    return m.DoesExist(field)
end function
function LangName(code as String) as String
    return code
end function
function SingleLangName(code as String) as String
    return code
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.video = {HasField:HasVideoField, availableAudioTracks:[], videoFormat:"avc", audioFormat:"aac_adts"}
    for each token in ["aac_adif", "aac_adts", "aac_latm"]
        m.video.audioFormat = token
        rows = GetAudioChoices()
        check_value("Documented AAC framing is shown as AAC: " + token, "Por defecto (AAC)", rows[0].label)
    end for
    m.video.audioFormat = "aac_invalid_token"
    check_value("Undocumented codec does not masquerade as a known format", "Por defecto (Códec sin confirmar)", GetAudioChoices()[0].label)
    m.video.audioFormat = "none"
    rows = GetAudioChoices()
    check_value("No playable audio is not called an active default track", true, rows[0].kind = "unavailable" and not rows[0].active and rows[0].label = "Sin audio reproducible")
    m.video.audioFormat = "ac3"
    check_value("A documented different codec remains distinct", "Por defecto (AC3)", GetAudioChoices()[0].label)
    m.video.audioFormat = "aac_adts"
    quality = GetQualityChoices()
    check_value("Automatic video quality does not expose an audio format", "H.264/AVC", quality[0].shortLabel)
    m.video.availableAudioTracks = [{Track:"en",Language:"en"},{Track:"es",Language:"es"}]
    m.video.currentAudioTrack = "es"
    rows = GetAudioChoices()
    check_value("Native language and effective track selection remain independent", true, rows.Count() = 2 and rows[1].active and rows[1].label = "es" and not rows[0].active)
    print "FAILURES=";m.failures
end sub
