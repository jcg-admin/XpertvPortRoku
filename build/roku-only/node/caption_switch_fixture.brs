function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function HasCaptionField(field as String) as Boolean
    return field = "globalCaptionMode" or field = "subtitleTrack"
end function
sub SubOff()
end sub
sub FlashAV(message as String)
end sub
sub LoadSub(url as String)
    m.loaded = url
end sub
sub Main()
    m.failures = 0
    m.video = {globalCaptionMode:"Off",subtitleTrack:"",HasField:HasCaptionField}
    ApplySubChoice({kind:"native",trackId:"case-cc",label:"Synthetic CC"})
    ApplySubChoice({kind:"srt",idx:0,url:"http://synthetic.invalid/caption.srt",label:"Synthetic SRT"})
    check_value("Switching to SRT clears Video native track selection", "", m.video.subtitleTrack)
    check_value("External subtitle mode disables native presentation", "Off", m.video.globalCaptionMode)
    check_value("External subtitle request remains selected", "http://synthetic.invalid/caption.srt", m.loaded)
    ApplySubChoice({kind:"native",trackId:"replacement-cc",label:"Replacement CC"})
    check_value("Selecting native again updates active track and mode", "replacement-cc:On", m.video.subtitleTrack + ":" + m.video.globalCaptionMode)
    print "FAILURES="; m.failures.ToStr()
end sub
