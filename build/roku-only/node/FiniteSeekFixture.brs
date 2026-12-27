sub SyncVodDurationFromVideo()
    m.vodDuration = m.video.duration
end sub
sub UpdateVodProgress(position as Dynamic)
    m.progress = position
end sub
function Tern(value as Boolean, yes as String, no as String) as String
    if value then return yes
    return no
end function
sub FlashAV(message as String)
end sub
sub Main()
    m.failures = 0
    m.video = {position:0.5,duration:1.25,state:"paused",control:"pause"}
    m.progress = 0.5
    SeekBy(15)
    check_value("Short paused VOD forward avoids a non-forward seek", true, m.video.seek = invalid)
    check_value("Short VOD progress remains nonnegative and unchanged", 0.5, m.progress)
    m.video.duration = 60
    m.video.position = 55
    SeekBy(15)
    check_value("Long VOD retains its end guard", 58, m.video.seek)
    check_value("Manual seeking does not change pause control", "pause", m.video.control)
    print "FAILURES="; m.failures.ToStr()
end sub
