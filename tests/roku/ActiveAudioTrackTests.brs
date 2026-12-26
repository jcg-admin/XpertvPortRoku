function FixtureHasField(name as String) as Boolean
    return m.DoesExist(name)
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub Main()
    m.failures = 0
    m.video = {HasField:FixtureHasField, audioTrack:"requested", currentAudioTrack:"rendered"}
    check_value("Effective track wins over a different selection", "rendered", GetActiveAudioTrackId())
    m.video.currentAudioTrack = {Track:"rendered_legacy"}
    check_value("Effective compatibility-field identity wins", "rendered_legacy", GetActiveAudioTrackId())
    m.video.currentAudioTrack = ""
    check_value("Selected identity is fallback before effective report", "requested", GetActiveAudioTrackId())
    m.video = invalid
    check_value("No Video node has no active track", "", GetActiveAudioTrackId())
    print "FAILURES=";m.failures
end sub
