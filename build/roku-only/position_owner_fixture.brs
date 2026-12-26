function pos_data() as Integer
    return 1
end function
function has_video_field(name as String) as Boolean
    return name = "audioTrack"
end function
sub RenderSubAt(position as Integer)
    m.rendered.Push(position)
end sub
sub UpdateVodProgress(position as Integer)
end sub
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.osd = {visible: false}
    m.rendered = []
    m.video = {content:invalid, audioTrack:"old-en", HasField:has_video_field,
               availableAudioTracks:[{Track:"old-en",Language:"en"},{Track:"old-es",Language:"es"}]}
    m.autoAudioPicked = false
    m.manualAudioSet = false
    OnPosition({GetData:pos_data})
    check_value("Retired content cannot change audio selection", "old-en", m.video.audioTrack)
    check_value("Retired content cannot latch audio selection", false, m.autoAudioPicked)
    check_value("Retired content cannot render subtitles", 0, m.rendered.Count())
    m.video.content = {}
    m.video.audioTrack = "new-en"
    m.video.availableAudioTracks = [{Track:"new-en",Language:"en"},{Track:"new-es",Language:"es"}]
    m.autoAudioPicked = false
    m.rendered = []
    OnPosition({GetData:pos_data})
    check_value("Current content may select Spanish", "new-es", m.video.audioTrack)
    check_value("Current content latches audio selection", true, m.autoAudioPicked)
    check_value("Current content can render subtitles", 1, m.rendered.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
