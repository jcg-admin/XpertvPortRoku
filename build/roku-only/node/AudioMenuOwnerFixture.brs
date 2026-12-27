function HasVideoField(field as String) as Boolean
    return m.DoesExist(field)
end function
function LangName(code as String) as String
    return code
end function
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.video = {HasField:HasVideoField, currentAudioTrack:"retired", availableAudioTracks:[{Track:"english", Language:"eng"},{Track:"spanish", Language:"spa"}]}
    rows = GetAudioChoices()
    check_value("Unmatched current ID does not mark any track active", true, rows.Count() = 2 and not rows[0].active and not rows[1].active)
    m.video.currentAudioTrack = "spanish"
    rows = GetAudioChoices()
    check_value("Matching native ID selects exactly its own row", true, rows[1].active and not rows[0].active)
    m.video.currentAudioTrack = ""
    rows = GetAudioChoices()
    check_value("Missing effective identity retains existing default", true, rows[0].active and not rows[1].active)
    print "FAILURES="; m.failures.ToStr()
end sub
