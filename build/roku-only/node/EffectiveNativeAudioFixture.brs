function AudioEventData() as Dynamic
    return m.data
end function

sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.top = {detectedAudioFormat: ""}
    m.video = {identity:"active", IsSameNode:SameVideoNode, HasField:HasVideoField, content:{}, audioTrack:"english", currentAudioTrack:"english", audioFormat:"aac"}
    m.video.availableAudioTracks = [{Track:"english", Language:"eng"}, {Track:"spanish", Language:"spa"}]
    signal = {GetRoSGNode:ReadVideoNode, GetData:AudioEventData, node:m.video, data:"aac"}

    OnAvailableAudioTracks(signal)
    check_value("Preference requests Spanish without claiming effective playback", true, m.autoAudioPicked and m.video.audioTrack = "spanish" and GetActiveAudioTrackId() = "english")
    OnAudioFormat(signal)
    rows = GetAudioChoices()
    check_value("While English is effective only its row is active", true, rows.Count() = 2 and rows[0].trackId = "english" and rows[0].active and rows[1].trackId = "spanish" and not rows[1].active)
    check_value("Effective AAC is global and neither track label infers a codec", true, m.top.detectedAudioFormat = "aac" and rows[0].label = "English" and rows[1].label = "Español")

    OnAvailableAudioTracks(signal)
    check_value("Repeated notice preserves the request and native fallback", true, m.video.audioTrack = "spanish" and GetActiveAudioTrackId() = "english")

    ' Roku informa la pista efectiva por separado; el fixture no verifica decodificación.
    m.video.currentAudioTrack = "spanish"
    m.video.audioFormat = "eac3"
    OnAudioFormat(signal)
    check_value("Delayed AAC value cannot replace the current reported format", "aac", m.top.detectedAudioFormat)
    signal.data = "eac3"
    OnAudioFormat(signal)
    OnAvailableAudioTracks(signal)
    rows = GetAudioChoices()
    check_value("Effective Spanish becomes the only active row without guessing its codec label", true, not rows[0].active and rows[1].active and rows[1].label = "Español" and m.top.detectedAudioFormat = "eac3" and m.video.audioTrack = "spanish")
    print "FAILURES="; m.failures.ToStr()
end sub
