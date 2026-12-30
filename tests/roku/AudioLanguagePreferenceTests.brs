function FakeAudioPreferenceRegistry() as Dynamic
    return m.registry
end function
function PrefExists(key as String) as Boolean
    return key = "audio_language" and m.raw <> invalid
end function
function PrefRead(key as String) as String
    return m.raw
end function
function PrefWrite(key as String, value as String) as Boolean
    if key <> "audio_language" or m.rejectWrite then return false
    m.raw = value
    return true
end function
function PrefDelete(key as String) as Boolean
    if key <> "audio_language" then return false
    m.raw = invalid
    return true
end function
function PrefFlush() as Boolean
    return m.rejectFlush <> true
end function
function AudioFixtureField(field as String) as Boolean
    return m.DoesExist(field)
end function
sub RenderPlayerMenu()
end sub
sub SetupAutomaticChoice(mode as String, tracks as Object)
    m.registry.raw = mode
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.manualAudioSet = false
    m.autoAudioPicked = false
    m.video = {content:{},currentAudioTrack:"original",audioTrack:"original",
        HasField:AudioFixtureField, availableAudioTracks:tracks}
end sub
sub Main()
    m.failures = 0
    m.registry = {raw:"automatic",rejectWrite:false,Exists:PrefExists,Read:PrefRead,Write:PrefWrite,Delete:PrefDelete,Flush:PrefFlush}
    SetupAutomaticChoice("english", [{Track:"spa",Language:"spa"},{Track:"eng",Language:"eng"}])
    AutoSelectSpanishAudio()
    check_value("Explicit English selects unique observed native ID without confirming effective playback", true, m.video.audioTrack = "eng" and m.video.currentAudioTrack = "original")
    SetupAutomaticChoice("english", [{Track:"spa",Language:"spa"},{Track:"eng1",Language:"eng"},{Track:"eng2",Language:"en-US"}])
    AutoSelectSpanishAudio()
    check_value("Ambiguous English cannot choose a different language or ordinal", true, m.video.audioTrack = "original" and not m.autoAudioPicked)
    SetupAutomaticChoice("spanish", [{Track:"mx",Language:"es-MX"},{Track:"es",Language:"es-ES"}])
    AutoSelectSpanishAudio()
    check_value("Explicit broad Spanish cannot guess between distinct observed tracks", true, m.video.audioTrack = "original" and not m.autoAudioPicked)
    SetupAutomaticChoice("english", [{Track:"spa",Language:"spa"},{Track:"unknown",Language:"und",Name:"English"}])
    AutoSelectSpanishAudio()
    check_value("Missing explicit English cannot infer language from a name or select Spanish", true, m.video.audioTrack = "original" and not m.autoAudioPicked)
    SetupAutomaticChoice("spanish", [{Track:"eng",Language:"eng"},{Track:"locale",Language:"es-MX"}])
    AutoSelectSpanishAudio()
    check_value("Explicit Spanish selects one valid regional language ID", "locale", m.video.audioTrack)
    SetupAutomaticChoice("spanish", [{Track:"only",Language:"spa"}])
    AutoSelectSpanishAudio()
    check_value("Single unique explicit Spanish track may be requested", "only", m.video.audioTrack)
    SetupAutomaticChoice("automatic", [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}])
    AutoSelectSpanishAudio()
    check_value("Automatic preserves established Spanish preference", "spa", m.video.audioTrack)
    SetupAutomaticChoice("english", [{Track:"spa",Language:"spa"},{Track:"eng",Language:"eng"}])
    m.manualAudioSet = true
    AutoSelectSpanishAudio()
    check_value("Manual selection is not replaced by local preference", "original", m.video.audioTrack)
    if CheckPreferencePersistence() then CheckAudioPreferenceStorage()
    print "FAILURES=";m.failures
end sub

sub CheckAudioPreferenceStorage()
    m.registry.raw = invalid
    check_value("Missing local key defaults to automatic", "automatic", AudioLanguagePreference())
    m.registry.raw = "invalid"
    check_value("Malformed local enum defaults to automatic", "automatic", AudioLanguagePreference())
    check_value("Unknown mode cannot be persisted", false, SaveAudioLanguagePreference("anything"))
    check_value("Valid local mode persists and reads back", true, SaveAudioLanguagePreference("english") and AudioLanguagePreference() = "english")
    m.registry.rejectWrite = true
    check_value("Rejected write preserves prior mode", true, not SaveAudioLanguagePreference("spanish") and AudioLanguagePreference() = "english")
    m.registry.rejectWrite = false
    m.registry.rejectFlush = true
    check_value("Failed flush rolls back previous stored value", true, not SaveAudioLanguagePreference("spanish") and AudioLanguagePreference() = "english")
    m.registry.raw = invalid
    check_value("Failed first save cannot leave a new preferred language", true, not SaveAudioLanguagePreference("spanish") and AudioLanguagePreference() = "automatic")
end sub
