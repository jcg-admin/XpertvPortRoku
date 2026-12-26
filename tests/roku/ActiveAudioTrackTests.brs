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
    m.video.currentAudioTrack = {Track:"effective",TrackName:"fallback-track-name",Id:"fallback-id"}
    check_value("Track field wins over other native identity fields", "effective", GetActiveAudioTrackId())
    m.video.currentAudioTrack = {Track:"",TrackName:"fallback-track-name",Id:"fallback-id"}
    check_value("TrackName wins when Track is empty", "fallback-track-name", GetActiveAudioTrackId())
    m.video.currentAudioTrack = {Id:"fallback-id"}
    check_value("Id is used if other native identity fields are absent", "fallback-id", GetActiveAudioTrackId())
    m.video.currentAudioTrack = ""
    check_value("Selected identity is fallback before effective report", "requested", GetActiveAudioTrackId())
    m.video = invalid
    check_value("No Video node has no active track", "", GetActiveAudioTrackId())
    print "FAILURES=";m.failures
end sub
