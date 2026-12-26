function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(choice as Boolean, yes as String, no as String) as String
    if choice then return yes
    return no
end function
sub UpdateVodProgress(position as Integer)
end sub
sub FlashAV(message as String)
end sub
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.video = {state:"playing", duration:40, position:30}
    m.vodDuration = 0
    SeekBy(15)
    check_value("Short current Video duration bounds VOD forward seek", 38, m.video.seek)
    m.video = {state:"paused", duration:60, position:55}
    m.vodDuration = 100
    SeekBy(15)
    check_value("Sixty-second current Video overrides old duration", 58, m.video.seek)
    m.video = {state:"paused", duration:0, position:55}
    m.vodDuration = 65
    SeekBy(15)
    check_value("Unknown duration retains an existing VOD bound", 63, m.video.seek)
    m.video = {state:"buffering", duration:20, position:30}
    m.vodDuration = 60
    SeekBy(15)
    check_value("Buffering does not claim a new authoritative duration", 45, m.video.seek)
    print "FAILURES="; m.failures.ToStr()
end sub
