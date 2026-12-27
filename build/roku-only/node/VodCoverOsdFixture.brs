sub UpdateClock(event as Dynamic)
end sub
sub UpdateVodOsdMeta()
end sub
sub UpdateVodProgress(position as Integer)
    m.displayPosition = position
end sub
sub Main()
    CheckCoverUpdates()
    m.top.displayMode = "fullscreen"
    m.osdMode = "vod"
    m.osd = {visible:false}
    m.liveOsd = {visible:true}
    m.video = {state:"paused", position:12, duration:90}
    m.vodDuration = 95
    ShowOSD()
    check_value("VOD OSD displays the current playback position", true, m.osd.visible and not m.liveOsd.visible and m.displayPosition = 12)
    print "FAILURES="; m.failures.ToStr()
end sub
