function CurrentWatchScope() as Dynamic
    if m.foreign then return "v1:"+String(64,"b")
    return "v1:"+String(64,"a")
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.providerContext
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
sub FlashAV(message as String)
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
    m.providerContext="provider-a"
    m.vodPlaybackCatalogContext=m.providerContext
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
    m.vodSubs=[]
    m.srtTask=invalid
    m.subCache=CreateSubtitleCache()
    m.subCachePolicy=invalid
    m.subCues=[]
    m.subLabel={text:""}
    m.subShadow={text:""}
    m.subGroup={visible:false}
    m.subOffset=0
    m.video.position=31
    m.externalSubtitleRequest=invalid
    m.externalSubtitleRestoreAttempt=invalid
    m.subtitleTaskCount=0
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
    CheckExternalWatchLanguage()
    CheckTechnicalTrackContext()
    CheckRetiredManualTrackActions()
    Setup()
    url="https://fixture.invalid/retired-srt"
    ExternalRoster(url)
    m.providerContext="provider-b"
    ChooseExternal(url)
    late=m.srtTask
    check_value("Retired context cannot start a manual SRT request",true,late=invalid)
    PublishExternal(late)
    check_value("Retired context cannot present SRT cues after unowned request",true,m.subCues.Count()=0 and not m.subGroup.visible)
    Setup()
    m.vodWatchAttemptScope=invalid
    ExternalRoster(url)
    ChooseExternal(url)
    direct=m.srtTask
    check_value("Current technical context supports SRT without durable scope",true,direct<>invalid)
    m.providerContext="provider-b"
    PublishExternal(direct)
    check_value("Retired unscoped SRT completion cannot display old cues",true,m.srtTask=invalid and m.subCues.Count()=0 and not m.subGroup.visible)
    boxed=CreateObject("roInt")
    boxed.SetInt(100)
    check_value("Owned native boxed integer duration is accepted",100,WatchNativeDuration(boxed))
    boxed.SetInt(0)
    check_value("Invalid boxed duration remains rejected",invalid,WatchNativeDuration(boxed))
    print "FAILURES=";m.failures
end sub

function FixtureSubtitleTask() as Object
    m.subtitleTaskCount++
    return {id:m.subtitleTaskCount,IsSameNode:FixtureSame,ObserveField:FixtureSubtitleObserve,UnobserveField:FixtureSubtitleDetach,resultCode:"ready",control:""}
end function
function FixtureSubtitleObserve(field as String, callback as String) as Boolean
    return true
end function
sub FixtureSubtitleDetach(field as String)
end sub
sub ExternalRoster(url as String)
    m.vodSubs=[{lang:"es",url:"https://fixture.invalid/spanish.srt"},{lang:"en-US",url:url}]
    m.video.globalCaptionMode="Off"
end sub
sub ChooseExternal(url as String)
    ApplySubChoice({kind:"srt",idx:1,url:url,label:"English"})
end sub
sub PublishExternal(task as Object)
    if task=invalid then return
    task.cues=[{s:30,e:34,t:"Synthetic subtitle"}]
    OnSrtParsed({node:task,field:"cues",GetRoSGNode:FixtureNode,GetData:FixtureData})
end sub
sub CheckExternalWatchLanguage()
    Setup()
    m.registry.raw=""
    oldUrl="https://fixture.invalid/english.srt?token=old"
    ExternalRoster(oldUrl)
    ChooseExternal(oldUrl)
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Pending external subtitle does not persist a language",true,row.subtitleMode=invalid and row.subtitleLanguage=invalid)
    PublishExternal(m.srtTask)
    SaveVodWatchProgress(m.vodWatchProgressConfirmed,120,true)
    row=ParseJson(m.registry.raw)[0]
    check_value("Prepared explicit external subtitle persists only its language",true,row.subtitleMode="external" and row.subtitleLanguage="eng-us" and Instr(1,m.registry.raw,"fixture.invalid")=0 and Instr(1,m.registry.raw,"token")=0)
    saved=m.registry.raw
    newUrl="https://fixture.invalid/rotated.srt?token=new"
    Setup()
    ExternalRoster(newUrl)
    SaveAdvance()
    check_value("Fresh license unique language restores rotated resource without changing CC",true,m.srtTask<>invalid and m.srtTask.url=newUrl and m.video.globalCaptionMode="Off" and m.subLabel.text="" and m.subLangIdx=1)
    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    m.vodSubs.Push({lang:"eng-us",url:"https://fixture.invalid/duplicate.srt"})
    SaveAdvance()
    check_value("Duplicate external languages do not restore",true,m.srtTask=invalid and m.subLangIdx=-1)
    Setup()
    m.registry.raw=saved
    m.vodSubs=[{lang:"jpn",url:newUrl}]
    m.video.globalCaptionMode="Off"
    SaveAdvance()
    check_value("Absent external language does not restore",true,m.srtTask=invalid and m.subLangIdx=-1)
    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    m.video.globalCaptionMode="On"
    SaveAdvance()
    check_value("System CC On prevents automatic external overlay",true,m.srtTask=invalid and m.video.globalCaptionMode="On")
    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    ApplySubChoice({kind:"off"})
    SaveAdvance()
    check_value("Manual Off prevents stored external restoration",true,m.srtTask=invalid and m.subLangIdx=-1)
    Setup()
    m.registry.raw=""
    ExternalRoster(oldUrl)
    ChooseExternal(oldUrl)
    pending=m.srtTask
    m.foreign=true
    PublishExternal(pending)
    check_value("Scope-revoked external completion cannot publish cues",true,m.srtTask=invalid and m.subCues.Count()=0 and m.subLabel.text="" and not m.subGroup.visible)
    Setup()
    m.registry.raw=""
    ExternalRoster(oldUrl)
    ChooseExternal(oldUrl)
    pending=m.srtTask
    m.vodSubs[1].url=newUrl
    PublishExternal(pending)
    check_value("Changed license resource cannot publish old external cues",true,m.srtTask=invalid and m.subCues.Count()=0 and m.subLabel.text="" and not m.subGroup.visible)

    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    SaveAdvance()
    pending=m.srtTask
    m.video.globalCaptionMode="On"
    OnCaptionProjectionChanged(Notice("globalCaptionMode",3))
    PublishExternal(pending)
    check_value("System mode revocation retires a pending restored external overlay",true,m.srtTask=invalid and m.subLangIdx=-1 and pending<>invalid and pending.control="STOP" and m.video.globalCaptionMode="On" and m.subCues.Count()=0)
    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    SaveAdvance()
    PublishExternal(m.srtTask)
    m.video.globalCaptionMode="On"
    OnCaptionProjectionChanged(Notice("globalCaptionMode",3))
    check_value("System mode revocation clears a prepared restored overlay",true,m.subLangIdx=-1 and not m.subGroup.visible and m.subCues.Count()=0 and m.video.globalCaptionMode="On")
    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    m.vodSubs.Push({lang:"ja",url:newUrl})
    SaveAdvance()
    check_value("Contradictory languages for one external URL do not restore",true,m.srtTask=invalid and m.subLangIdx=-1)
    Setup()
    m.registry.raw=saved
    ExternalRoster(newUrl)
    m.video.globalCaptionMode="On"
    SaveAdvance()
    m.video.globalCaptionMode="Off"
    p={contentId:"title",seriesId:"series",generation:2,attempt:3,position:32,duration:100}
    ObserveVodWatchProgress(p,102)
    check_value("Turning system captions Off later does not retry the automatic overlay",true,m.srtTask=invalid and m.subLangIdx=-1)
    projected=ProjectWatchRecord({scope:CurrentWatchScope(),contentId:"title",seriesId:"series",position:31,subtitleMode:"external",subtitleLanguage:"und-us"})
    check_value("Undetermined language never becomes an external preference",true,projected.subtitleMode=invalid and projected.subtitleLanguage=invalid)
end sub

sub CheckTechnicalTrackContext()
    Setup()
    m.registry.raw=""
    ChooseEnglish()
    ConfirmEnglish()
    SaveAdvance()
    saved=m.registry.raw
    Setup()
    RestoreInventory()
    m.providerContext="provider-b"
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Retired technical context cannot restore native tracks in same scope",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    m.vodPlaybackCatalogContext=invalid
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Missing technical owner cannot restore durable tracks",true,m.video.audioTrack="new-es" and m.video.subtitleTrack="new-es-cc")
    Setup()
    RestoreInventory()
    m.providerContext="provider-b"
    m.vodPlaybackCatalogContext="provider-b"
    OnAvailableAudioTracks(Notice("availableAudioTracks",3))
    OnCaptionProjectionChanged(Notice("availableSubtitleTracks",3))
    check_value("Fresh technical session with same scope restores durable languages",true,m.video.audioTrack="new-en" and m.video.subtitleTrack="new-en-cc")
    Setup()
    m.registry.raw=""
    ChooseEnglish()
    ConfirmEnglish()
    m.providerContext="provider-b"
    SaveAdvance()
    row=ParseJson(m.registry.raw)[0]
    check_value("Retired technical context cannot persist a track selection",true,row.audioLanguage=invalid and row.subtitleMode=invalid)
    Setup()
    m.registry.raw=""
    url="https://fixture.invalid/srt"
    ExternalRoster(url)
    ChooseExternal(url)
    pending=m.srtTask
    m.providerContext="provider-b"
    PublishExternal(pending)
    check_value("Late SRT completion is retired by technical context replacement",true,m.srtTask=invalid and m.subCues.Count()=0 and not m.subGroup.visible)
    Setup()
    m.registry.raw=saved
    ChooseEnglish()
    m.providerContext="provider-b"
    m.video.currentAudioTrack="eng-id"
    OnCurrentAudioTrack(Notice("currentAudioTrack",3))
    m.video.currentSubtitleTrack="en-cc"
    OnCaptionProjectionChanged(Notice("currentSubtitleTrack",3))
    check_value("Late effective native notice cannot confirm a retired request",true,m.nativeAudioPreference<>invalid and m.nativeAudioPreference.confirmed<>true and m.nativeCaptionPreference<>invalid and m.nativeCaptionPreference.confirmed<>true)
end sub

function CurPos() as Integer
    return 31
end function
function VodSourceSwitchPosition() as Integer
    return 31
end function
function QueueVodPausedSourceChoice(kind as String, index as Integer, choice as Object) as Boolean
    m.routeWrites++
    return true
end function
sub PlayVodUrlAt(index as Integer)
    m.routeWrites++
end sub
sub CheckRetiredManualTrackActions()
    Setup()
    m.providerContext="provider-b"
    ApplyAudioChoice({kind:"native",trackId:"eng-id",label:"English"})
    check_value("Retired technical context rejects manual native audio",true,m.video.audioTrack="spa-id" and m.nativeAudioPreference=invalid and m.manualAudioSet=false)
    Setup()
    m.providerContext="provider-b"
    ApplySubChoice({kind:"native",trackId:"en-cc",label:"English"})
    check_value("Retired technical context rejects manual native CC",true,m.video.subtitleTrack="es-cc" and m.nativeCaptionPreference=invalid and m.nativeSubTrack="")
    Setup()
    m.providerContext="provider-b"
    ApplySubChoice({kind:"off"})
    check_value("Retired technical context cannot switch system CC Off",true,m.video.globalCaptionMode="On" and m.video.subtitleTrack="es-cc" and m.captionOffRequested=false)
    Setup()
    m.tsSelectable=true
    m.tsAudioTracks=[{pid:101},{pid:102}]
    m.vodTargetAudioIdx=0
    m.vodUrlIdx=1
    m.routeWrites=0
    m.providerContext="provider-b"
    ApplyAudioChoice({kind:"tsidx",idx:1,label:"English"})
    check_value("Retired technical context cannot change TS route or seek",true,m.routeWrites=0 and m.vodTargetAudioIdx=0 and m.video.position=31)
    Setup()
    m.providerContext=invalid
    ApplyAudioChoice({kind:"native",trackId:"eng-id",label:"English"})
    ApplySubChoice({kind:"off"})
    check_value("Previously owned renderer with unavailable context rejects manual actions",true,m.video.audioTrack="spa-id" and m.video.globalCaptionMode="On")
    Setup()
    m.vodWatchAttemptScope=invalid
    ApplyAudioChoice({kind:"native",trackId:"eng-id",label:"English"})
    ApplySubChoice({kind:"native",trackId:"en-cc",label:"English"})
    check_value("Direct technical playback without local scope accepts manual tracks",true,m.video.audioTrack="eng-id" and m.video.subtitleTrack="en-cc" and m.video.position=31)
    Setup()
    m.osdMode="live"
    m.acceptLiveVideoEvents=true
    m.providerContext="provider-b"
    ApplyAudioChoice({kind:"native",trackId:"eng-id",label:"English"})
    ApplySubChoice({kind:"off"})
    check_value("Live controls do not inherit VOD technical-context guard",true,m.video.audioTrack="eng-id" and m.video.globalCaptionMode="Off")
end sub
