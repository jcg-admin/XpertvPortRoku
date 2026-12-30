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
    m.notice = message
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
    if CheckObservedSeek() then CheckRequestedAndObservedSeek()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckRequestedAndObservedSeek()
    m.osdMode = "vod"
    m.video = {position:20, duration:120, state:"paused", control:"pause"}
    m.progress = 20
    m.notice = ""
    SeekBy(15)
    check_value("Forward request remains separate from observed position and needs no popup", true, m.video.seek = 35 and m.progress = 20 and m.notice = "" and m.video.control = "pause")
    m.video = {position:35, duration:120, state:"playing", control:"play"}
    m.progress = 35
    m.notice = ""
    SeekBy(-15)
    check_value("Backward request preserves observed position and playing without a popup", true, m.video.seek = 20 and m.progress = 35 and m.notice = "" and m.video.control = "play")
    m.video.position = 0
    m.video.seek = invalid
    m.progress = 0
    m.notice = ""
    SeekBy(-15)
    check_value("Boundary no-op does not move progress or issue feedback", true, m.video.seek = invalid and m.progress = 0 and m.notice = "" and m.video.control = "play")
end sub
