function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function HasCaptionField(field as String) as Boolean
    return field = "globalCaptionMode" or field = "subtitleTrack"
end function
sub SubOff()
    m.offCalls++
end sub
sub FlashAV(message as String)
end sub
sub LoadSub(url as String)
    m.loaded = url
end sub
sub Main()
    m.failures = 0
    m.offCalls = 0
    m.video = {state:"playing",globalCaptionMode:"Off",subtitleTrack:"",currentSubtitleTrack:"",HasField:HasCaptionField,
        availableSubtitleTracks:[{TrackName:"case-cc",Language:"es"},{Track:"replacement-cc",Language:"en"}]}
    ApplySubChoice({kind:"native",trackId:"case-cc",label:"Synthetic CC"})
    if CheckCurrentNativeAdmission()
        check_value("First explicit native track is requested before switching to SRT",true,m.video.subtitleTrack="case-cc" and m.video.globalCaptionMode="On" and m.video.currentSubtitleTrack="")
    end if
    ApplySubChoice({kind:"srt",idx:0,url:"http://synthetic.invalid/caption.srt",label:"Synthetic SRT"})
    check_value("Switching to SRT clears Video native track selection", "", m.video.subtitleTrack)
    check_value("External subtitle mode disables native presentation", "Off", m.video.globalCaptionMode)
    check_value("External subtitle request remains selected", "http://synthetic.invalid/caption.srt", m.loaded)
    ApplySubChoice({kind:"native",trackId:"replacement-cc",label:"Replacement CC"})
    check_value("Selecting native again updates active track and mode", "replacement-cc:On", m.video.subtitleTrack + ":" + m.video.globalCaptionMode)
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodSubs = [{url:"fixture-current.srt"}]
    m.loaded = ""
    ApplySubChoice({kind:"srt",idx:0,url:"fixture-retired.srt",label:"Retired title"})
    check_value("A stale title URL cannot clear a current native track or load captions", true, m.loaded = "" and m.video.subtitleTrack = "replacement-cc" and m.video.globalCaptionMode = "On" and m.subLangIdx = -1)
    m.loaded = ""
    ApplySubChoice({kind:"srt",idx:1,url:"fixture-current.srt",label:"Out of range"})
    check_value("A stale ordinal cannot bind to the current title URL", true, m.loaded = "" and m.subLangIdx <> 1)
    ApplySubChoice({kind:"srt",idx:0,url:"fixture-current.srt",label:"Current title"})
    check_value("The installed title can select the exact current SRT row", true, m.loaded = "fixture-current.srt" and m.subLangIdx = 0 and m.video.subtitleTrack = "" and m.video.globalCaptionMode = "Off")
    if CheckCurrentNativeAdmission()
        previousOffCalls = m.offCalls
        ApplySubChoice({kind:"native",trackId:"missing-cc",label:"Missing track"})
        check_value("Missing native ID cannot discard the active SRT request",true,m.loaded="fixture-current.srt" and m.subLangIdx=0 and m.video.subtitleTrack="" and m.offCalls=previousOffCalls)
        m.video.availableSubtitleTracks.Push({TrackName:"replacement-cc",Language:"es"})
        ApplySubChoice({kind:"native",trackId:"replacement-cc",label:"Ambiguous track"})
        check_value("Ambiguous native ID cannot discard the active SRT request",true,m.loaded="fixture-current.srt" and m.subLangIdx=0 and m.video.subtitleTrack="" and m.video.globalCaptionMode="Off" and m.offCalls=previousOffCalls)
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
