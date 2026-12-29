function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub FlashAV(message as String)
    m.notice = message
end sub

sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.video = {audioTrack:"original", currentAudioTrack:"original"}
    english = {kind:"native",trackId:"eng",label:"Inglés"}
    ApplyAudioChoice(english)
    check_value("Requested English does not confirm effective playback", true, m.video.audioTrack = "eng" and m.video.currentAudioTrack = "original" and m.manualAudioSet and m.notice = "Audio solicitado: Inglés")
    m.video.currentAudioTrack = invalid
    ApplyAudioChoice(english)
    check_value("Absent effective field cannot confirm the request", "Audio solicitado: Inglés", m.notice)
    m.video.currentAudioTrack = "eng"
    ApplyAudioChoice(english)
    check_value("Observed effective English can be shown as current", "Audio: Inglés", m.notice)
    m.probeTask = {}
    m.notice = ""
    m.video.audioTrack = "original"
    ApplyAudioChoice(english)
    check_value("A pending source accepts no stale request or notice", true, m.video.audioTrack = "original" and m.notice = "")
    m.osdMode = "live"
    m.video.currentAudioTrack = "original"
    ApplyAudioChoice(english)
    check_value("Live retains existing manual feedback", true, m.video.audioTrack = "eng" and m.notice = "Audio: Inglés")
    CheckMenuConfirmation()
    print "FAILURES="; m.failures
end sub
