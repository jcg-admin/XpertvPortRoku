function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

function Tern(choice as Boolean, yes as String, no as String) as String
    if choice then return yes
    return no
end function

sub UpdateVodProgress(position as Dynamic)
    m.progress = position
end sub

sub FlashAV(message as String)
    m.notice = message
end sub

sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodDuration = 0
    m.video = { state: "playing", position: 119, duration: 120, control: "play" }
    m.progress = 119
    m.notice = ""
    SeekBy(15)
    check_value("Forward near the end does not set a backward seek", true, m.video.seek = invalid)
    check_value("Ignored forward command keeps the visible progress", 119, m.progress)
    check_value("Ignored forward command does not announce a false jump", "", m.notice)
    SeekBy(-15)
    check_value("Backward command still leaves the end zone", 104, m.video.seek)
    check_value("Manual seek does not change play control", "play", m.video.control)
    m.video = { state: "paused", position: 116, duration: 120, control: "pause" }
    SeekBy(15)
    check_value("Forward command below the end zone keeps the safe clamp", 118, m.video.seek)
    print "FAILURES="; m.failures.ToStr()
end sub
