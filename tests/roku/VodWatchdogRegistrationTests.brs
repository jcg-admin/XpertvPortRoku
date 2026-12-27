function RegisterTimerField(field as String, kind as String, notify as Boolean) as Boolean
    return field <> m.reject
end function
function ObserveTimerFire(field as String, callback as String) as Boolean
    return m.reject <> "fire"
end function
function CreateWatchdogRegistrationTimer() as Object
    m.proposed = {reject:m.reject, control:"stop", AddField:RegisterTimerField, ObserveField:ObserveTimerFire}
    return m.proposed
end function
sub Main()
    m.failures = 0
    m.vodWatchdogEnabled = true
    m.osdMode = "vod"
    m.video = {content:{}}
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodGen = 7
    m.audioMenuPlaybackSerial = 4
    for each field in ["vodGeneration", "playbackAttempt", "watchKind", "fire"]
        m.vodWatchTimer = invalid
        m.reject = field
        ArmVodWatchdog("startup")
        check_value("Rejected " + field + " cannot claim or start the timer", true, m.vodWatchTimer = invalid and m.proposed.control = "stop")
    end for
    m.vodWatchTimer = invalid
    m.reject = ""
    ArmVodWatchdog("buffering")
    wanted = m.vodWatchTimer
    check_value("Accepted timer owns the correct generation, attempt and duration", true, wanted <> invalid and wanted.control = "start" and wanted.duration = 20 and wanted.vodGeneration = 7 and wanted.playbackAttempt = 4 and wanted.watchKind = "buffering")
    print "FAILURES="; m.failures
end sub
