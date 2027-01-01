function CurrentWatchScope() as Dynamic
    if m.foreign then return "v1:"+String(64,"b")
    return "v1:"+String(64,"a")
end function
function FakeWatchRegistry() as Object
    return m.registry
end function
function RegistryExists(key as String) as Boolean
    return m.raw<>""
end function
function RegistryRead(key as String) as String
    return m.raw
end function
function RegistryWrite(key as String, raw as String) as Boolean
    m.raw=raw
    return true
end function
function RegistryFlush() as Boolean
    return true
end function
function FixtureSame(node as Object) as Boolean
    return node.id=m.id
end function
function FixtureHas(field as String) as Boolean
    return m.DoesExist(field)
end function
function FixtureNode() as Object
    return m.node
end function
function FixtureField() as String
    return m.field
end function
function FixtureData() as Dynamic
    return m.node[m.field]
end function
function FixtureInfo() as Object
    return {playbackNoticeEpoch:m.epoch}
end function
function Notice(field as String, epoch as Integer) as Object
    return {node:m.video,field:field,epoch:epoch,GetRoSGNode:FixtureNode,GetField:FixtureField,GetData:FixtureData,GetInfo:FixtureInfo}
end function
sub AutoSelectSpanishAudio()
end sub
sub RenderPlayerMenu()
end sub
sub SubOff()
end sub
sub FlashAV(message as String)
end sub
sub LoadSub(url as String)
end sub
function LangName(lang as String) as String
    return lang
end function
function AudioTokenPenalty(value as String) as Integer
    return 1000
end function
function VodVariantAudioTokens() as Object
    return []
end function
function GetActiveAudioTrackId() as String
    return ""
end function
function AudioLanguagePreference() as String
    return "automatic"
end function
function ReserveWatchStorageGuard() as Boolean
    return false
end function
sub Setup()
    m.foreign=false
    m.vodWatchAttemptScope=CurrentWatchScope()
    m.osdMode="vod"
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.vodSourceInstalled=true
    m.vodGen=2
    m.audioMenuPlaybackSerial=3
    m.top={vodContentId:"title",vodSeriesContentId:"series"}
    m.rendererVodTitle="title"
    m.rendererVodSeries="series"
    m.video={id:1,IsSameNode:FixtureSame,HasField:FixtureHas,state:"playing",content:{},playbackNoticeEpoch:3,audioTrack:"spa-id",currentAudioTrack:"spa-id",subtitleTrack:"es-cc",currentSubtitleTrack:"es-cc",globalCaptionMode:"On",availableAudioTracks:[{Track:"spa-id",Language:"spa"},{Track:"eng-id",Language:"eng"}],availableSubtitleTracks:[{TrackName:"es-cc",Language:"spa"},{TrackName:"en-cc",Language:"eng"}]}
    m.audioTracksHaveNoticeEpoch=true
    m.currentAudioTrackHasNoticeEpoch=true
    m.availableSubtitleTracksHasNoticeEpoch=true
    m.currentSubtitleTrackHasNoticeEpoch=true
    m.globalCaptionModeHasNoticeEpoch=true
    m.manualAudioSet=false
    m.nativeAudioPreference=invalid
    m.nativeCaptionPreference=invalid
    m.nativeCaptionManualOwner=invalid
    m.captionOffRequested=false
    m.subLangIdx=-1
    m.nativeSubTrack=""
    m.vodWatchProgressSample=invalid
    m.vodWatchProgressConfirmed=invalid
    m.vodWatchProgressWriteOwner=invalid
    m.vodWatchProgressLastWrite=invalid
    m.vodWatchReturned=invalid
end sub
sub SaveAdvance()
    p={contentId:"title",seriesId:"series",generation:2,attempt:3,position:30,duration:100}
    ObserveVodWatchProgress(p,100)
    p.position=31
    ObserveVodWatchProgress(p,101)
end sub
sub ChooseEnglish()
    RememberNativeAudioRequest("eng-id")
    m.manualAudioSet=true
    m.video.audioTrack="eng-id"
    ApplySubChoice({kind:"native",trackId:"en-cc",label:"English"})
end sub
sub ConfirmEnglish()
    m.video.currentAudioTrack="eng-id"
    OnCurrentAudioTrack(Notice("currentAudioTrack",3))
    m.video.currentSubtitleTrack="en-cc"
    OnCaptionProjectionChanged(Notice("currentSubtitleTrack",3))
end sub
sub RestoreInventory()
    m.video.availableAudioTracks=[{Track:"new-es",Language:"spa"},{Track:"new-en",Language:"eng"}]
    m.video.audioTrack="new-es"
    m.video.currentAudioTrack="new-es"
    m.video.availableSubtitleTracks=[{TrackName:"new-es-cc",Language:"spa"},{TrackName:"new-en-cc",Language:"eng"}]
    m.video.subtitleTrack="new-es-cc"
    m.video.currentSubtitleTrack="new-es-cc"
end sub
sub Main()
    m.failures=0
    m.registry={raw:"",Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush}
    Setup()
    ChooseEnglish()
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Pending choice is not durable",true,row.audioLanguage=invalid and row.subtitleMode=invalid)
    Setup()
    ChooseEnglish()
    ConfirmEnglish()
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Confirmed explicit native languages persist",true,row.audioLanguage="eng" and row.subtitleMode="language" and row.subtitleLanguage="eng")
    check_value("No track IDs are persisted",true,Instr(1,m.registry.raw,"eng-id")=0 and Instr(1,m.registry.raw,"en-cc")=0)
    saved=m.registry.raw
    Setup()
    RestoreInventory()
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Owned unique roster restores durable languages",true,m.video.audioTrack="new-en" and m.video.subtitleTrack="new-en-cc")
    check_value("Restoration never asserts effective tracks or changes mode",true,m.video.currentAudioTrack="new-es" and m.video.currentSubtitleTrack="new-es-cc" and m.video.globalCaptionMode="On")
    Setup()
    RestoreInventory()
    m.video.globalCaptionMode="Off"
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("System Off is not overridden",true,m.video.globalCaptionMode="Off" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    m.foreign=true
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Changed scope restores no tracks",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    m.video.availableAudioTracks.Push({Track:"other-en",Language:"eng"})
    m.video.availableSubtitleTracks.Push({TrackName:"other-en-cc",Language:"eng"})
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Ambiguous language restores neither track",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    OnAvailableAudioTracks(Notice("availableAudioTracks",2))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",2))
    check_value("Retired notices never restore tracks",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    m.manualAudioSet=true
    ApplySubChoice({kind:"native",trackId:"new-es-cc",label:"Spanish"})
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Manual selections take precedence",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    ApplySubChoice({kind:"off"})
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Explicit and effective Off persists",true,row.subtitleMode="off" and row.subtitleLanguage=invalid)
    Setup()
    RestoreInventory()
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Stored Off does not force system global mode",true,m.video.globalCaptionMode="On" and m.video.subtitleTrack="new-es-cc")
    m.registry.raw=saved
    Setup()
    RestoreInventory()
    m.top.vodSeriesContentId="other-series"
    m.rendererVodSeries="other-series"
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Same episode ID in another series restores neither",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    records=ParseJson(saved)
    records.Push(ParseJson(saved)[0])
    m.registry.raw=FormatJson(records)
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Duplicate scoped records restore neither",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    m.registry.raw=saved
    Setup()
    RestoreInventory()
    m.video.availableAudioTracks.Push({Track:"new-en",Language:"fra"})
    m.video.availableSubtitleTracks.Push({TrackName:"new-en-cc",Language:"fra"})
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Duplicate native IDs restore neither",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    m.audioTracksHaveNoticeEpoch=false
    m.availableSubtitleTracksHasNoticeEpoch=false
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Unowned unversioned roster cannot restore",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    m.video.currentAudioTrack="new-en"
    OnCurrentAudioTrack(Notice("currentAudioTrack",3))
    m.video.currentSubtitleTrack="new-en-cc"
    OnCaptionProjectionChanged(Notice("currentSubtitleTrack",3))
    m.video.audioTrack="new-es"
    m.video.currentAudioTrack="new-es"
    OnCurrentAudioTrack(Notice("currentAudioTrack",3))
    m.video.subtitleTrack="new-es-cc"
    m.video.currentSubtitleTrack="new-es-cc"
    OnCaptionProjectionChanged(Notice("currentSubtitleTrack",3))
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Independent system track change is not overwritten",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    m.registry.raw=""
    ChooseEnglish()
    ConfirmEnglish()
    m.video.availableAudioTracks[1].Language="und"
    m.video.availableSubtitleTracks[1].Language="und"
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Changed explicit language cannot be written",true,row.audioLanguage=invalid and row.subtitleMode=invalid)
    Setup()
    m.registry.raw=""
    ApplySubChoice({kind:"off"})
    m.video.globalCaptionMode="On"
    OnCaptionProjectionChanged(Notice("globalCaptionMode",3))
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Revoked Off is not written",true,row.subtitleMode=invalid)
    print "FAILURES=";m.failures
end sub
