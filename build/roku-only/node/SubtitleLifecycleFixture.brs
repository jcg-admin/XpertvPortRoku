function ReadNode() as Object
    return m.node
end function
function ReadCues() as Object
    return m.cues
end function
function SameTask(task as Object) as Boolean
    return task.url = m.url
end function
sub StopObserving(field as String)
    m.observed = field
end sub
sub DeliverDuplicateDuringDetach(field as String)
    m.detachCount += 1
    if m.detachCount <> 1 then return
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:m, cues:[]})
end sub
sub FlashAV(message as String)
    m.notice = message
end sub

function CreateFixtureSubtitleTask() as Object
    return m.nextSubtitleTask
end function
function ObserveFixtureCues(field as String, callback as String) as Boolean
    return m.observeAccepted
end function
sub Main()
    m.failures = 0
    m.fixtureSubtitleNow = 1000
    m.subLabel = {text: ""}
    m.subShadow = {text: ""}
    m.subGroup = {visible: false}
    m.subCache = {}
    m.subCues = []
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0.0
    m.video = {position: 0.75, HasField:FixtureHasCaptionField}
    stale = {url: "retired", isSameNode: SameTask, UnobserveField: StopObserving}
    owned = {url: "selected", isSameNode: SameTask, UnobserveField: StopObserving}
    m.srtTask = owned
    cues = [{s: 0.5, e: 1.0, t: "Cue A"}, {s: 2.0, e: 3.0, t: "Cue B"}]
    OnSrtParsed({GetRoSGNode: ReadNode, GetData: ReadCues, node: stale, cues: cues})
    check_value("Retired task neither displays nor fills cache", true, m.subCache.Count() = 0 and not m.subGroup.visible and m.srtTask.url = "selected")
    OnSrtParsed({GetRoSGNode: ReadNode, GetData: ReadCues, node: owned, cues: cues})
    check_value("Owned result releases its observer and task", true, owned.observed = "cues" and m.srtTask = invalid)
    check_value("Owned result caches cues and draws fractional position", true, m.subCache.selected.Count() = 2 and m.subGroup.visible and m.subLabel.text = "Cue A" and m.subShadow.text = "Cue A")
    OnSrtParsed({GetRoSGNode: ReadNode, GetData: ReadCues, node: owned, cues: []})
    check_value("Queued duplicate cannot erase current caption", "Cue A", m.subLabel.text)
    m.video.position = 2.5
    LoadSub("selected")
    check_value("Cached selection draws new position without creating a task", true, m.srtTask = invalid and m.subLabel.text = "Cue B" and m.subGroup.visible)
    SubOff()
    check_value("Off clears caption and shadow without discarding title cache", true, not m.subGroup.visible and m.subLabel.text = "" and m.subShadow.text = "" and m.subCache.Count() = 1)
    m.srtTask = owned
    OnSrtParsed({GetRoSGNode: ReadNode, GetData: ReadCues, node: owned, cues: []})
    check_value("Empty owned result hides captions and emits notice", true, not m.subGroup.visible and m.notice = "Subtítulo vacío" and m.srtTask = invalid)
    m.srtTask = stale
    ResetSubContent()
    check_value("Title reset retires pending task and invalidates title cache", true, stale.control = "STOP" and stale.observed = "cues" and m.srtTask = invalid and m.subCache.Count() = 0 and m.subLangIdx = -1)
    m.notice = ""
    m.subLangIdx = 0
    m.video.position = 0.75
    reentrant = {url:"owned", IsSameNode:SameTask, UnobserveField:DeliverDuplicateDuringDetach, detachCount:0}
    m.srtTask = reentrant
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:reentrant, cues:cues})
    check_value("Completed subtitle ownership is consumed before observer detachment", 1, reentrant.detachCount)
    check_value("A duplicate empty completion cannot flash an error beside valid captions", true, m.notice = "Subtítulos preparados" and m.subGroup.visible and m.subLabel.text = "Cue A" and m.subCache.owned.Count() = 2)
    if CheckSubtitleStartup()
        rejected = {ObserveField:ObserveFixtureCues, UnobserveField:StopObserving, observeAccepted:false}
        m.nextSubtitleTask = rejected
        LoadSub("unobserved")
        check_value("Rejected subtitle observer cannot leave an active or running task", true, m.srtTask = invalid and rejected.control <> "RUN")
        accepted = {ObserveField:ObserveFixtureCues, observeAccepted:true}
        m.nextSubtitleTask = accepted
        LoadSub("new-caption")
        check_value("A subsequent observed subtitle starts normally", true, m.srtTask.url = "new-caption" and accepted.control = "RUN" and not m.subGroup.visible)
    end if
    if CheckSubtitleStartup()
        m.nextSubtitleTask = invalid
        m.srtTask = invalid
        m.notice = ""
        LoadSub("missing-task")
        check_value("Missing subtitle task gives a controlled notice", true, m.srtTask = invalid and not m.subGroup.visible and m.notice = "No se pudieron cargar los subtítulos")
    end if
    if CheckSubtitleUrlIdentity()
        CheckExactSubtitleUrlCache()
    end if
    if CheckSubtitleTaskOwnership() then CheckReusedSubtitleUrlOwnership()
    if CheckSubtitleCycle() then CheckMalformedCycleRows()
    if CheckNativeCaptionReset() then CheckReusedVideoCaptionTrack()
    if CheckCaptionRoster() then CheckNativeAndExternalRoster()
    if CheckCycleOwner() then CheckCaptionModeOwnership()
    if CheckCachedSubtitleProjection() then CheckCacheMenuRefresh()
    if CheckInvalidSubtitleEncoding()
        m.subLangIdx = 0
        m.subLabel.text = "Old"
        m.subShadow.text = "Old"
        m.subGroup.visible = true
        failed = {url:"encoding", resultCode:"invalid_encoding", IsSameNode:SameTask, UnobserveField:StopObserving}
        m.srtTask = failed
        OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:failed, cues:cues})
        check_value("Invalid encoding rejects cues and clears old subtitle projection", true, m.subLangIdx = -1 and m.subCues.Count() = 0 and m.subLabel.text = "" and m.subShadow.text = "" and not m.subGroup.visible and m.notice = "Codificación de subtítulos no válida")
    end if
    if CheckPendingCaptionClock() then CheckSubtitleDuringSourceRecovery()
    if CheckSeekCaptionClock() then CheckSubtitleDuringPendingSeek()
    if CheckBoundedSubtitleCache() then CheckSubtitleCacheBounds()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckExactSubtitleUrlCache()
    ResetSubContent()
    m.subLangIdx = 0
    m.video.position = 0.75
    upperUrl = "https://media.example.invalid/Captions.srt?track=Es"
    lowerUrl = "https://media.example.invalid/captions.srt?track=es"
    firstTask = {ObserveField:ObserveFixtureCues, IsSameNode:SameTask, UnobserveField:StopObserving, observeAccepted:true}
    nextTask = {ObserveField:ObserveFixtureCues, IsSameNode:SameTask, UnobserveField:StopObserving, observeAccepted:true}
    m.nextSubtitleTask = firstTask
    LoadSub(upperUrl)
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:firstTask, cues:[{s:0.5, e:1.0, t:"Upper"}]})
    m.nextSubtitleTask = invalid
    LoadSub(upperUrl)
    check_value("An identical subtitle URL reuses the cached cues", true, m.srtTask = invalid and m.subLabel.text = "Upper")
    m.nextSubtitleTask = nextTask
    LoadSub(lowerUrl)
    check_value("A distinct case-sensitive URL requests its own cues", true, m.srtTask <> invalid and nextTask.control = "RUN" and not m.subGroup.visible)
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:nextTask, cues:[{s:0.5, e:1.0, t:"Lower"}]})
    check_value("A differently cased URL renders its own cues", "Lower", m.subLabel.text)
    LoadSub(upperUrl)
    check_value("Both exact subtitle URLs retain separate cache entries", true, m.subCache.Count() = 2 and m.subLabel.text = "Upper")
end sub

function SameSubtitleTaskIdentity(task as Object) as Boolean
    return task.identity = m.identity
end function

sub CheckReusedSubtitleUrlOwnership()
    ResetSubContent()
    sharedUrl = "https://media.example.invalid/Shared.srt"
    retired = {identity:"retired", ObserveField:ObserveFixtureCues, IsSameNode:SameSubtitleTaskIdentity, UnobserveField:StopObserving, observeAccepted:true}
    replacement = {identity:"replacement", ObserveField:ObserveFixtureCues, IsSameNode:SameSubtitleTaskIdentity, UnobserveField:StopObserving, observeAccepted:true}
    m.nextSubtitleTask = retired
    LoadSub(sharedUrl)
    ResetSubContent()
    m.subLangIdx = 0
    m.video.position = 0.75
    m.nextSubtitleTask = replacement
    LoadSub(sharedUrl)
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:retired, cues:[{s:0.5,e:1.0,t:"Retired"}]})
    check_value("Same URL cannot grant a retired task replacement ownership", true, retired.control = "STOP" and m.srtTask <> invalid and m.srtTask.identity = "replacement" and m.subCache.Count() = 0 and not m.subGroup.visible)
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:replacement, cues:[{s:0.5,e:1.0,t:"Replacement"}]})
    check_value("Replacement task owns cache and display after reset", true, m.srtTask = invalid and m.subCache.Count() = 1 and m.subGroup.visible and m.subLabel.text = "Replacement")
end sub

sub CheckMalformedCycleRows()
    ResetSubContent()
    m.vodSubs = [{lang:"es"}, {url:"next.srt", lang:"en"}]
    replacement = {ObserveField:ObserveFixtureCues, UnobserveField:StopObserving, observeAccepted:true}
    m.nextSubtitleTask = replacement
    CycleSub()
    foundTrack = false
    if m.srtTask <> invalid then foundTrack = m.srtTask.url = "next.srt" and m.subLangIdx = 1
    check_value("Cycling skips unusable records and starts the next real subtitle", true, foundTrack)
    m.subLangIdx = 1
    CycleSub()
    check_value("Cycling past the last real track still turns captions off", true, m.subLangIdx = -1 and m.srtTask = invalid and not m.subGroup.visible)
end sub

function FixtureHasCaptionField(field as String) as Boolean
    return m.DoesExist(field)
end function

sub CheckReusedVideoCaptionTrack()
    ResetSubContent()
    m.video = {position:0.75, HasField:FixtureHasCaptionField, subtitleTrack:"", globalCaptionMode:"Off", availableSubtitleTracks:[{TrackName:"old-title-caption",Language:"es"}]}
    ApplySubChoice({kind:"native",trackId:"old-title-caption",label:"Español"})
    check_value("A current manual caption installs its native track ID", true, m.nativeSubTrack = "old-title-caption" and m.video.subtitleTrack = "old-title-caption")
    ResetSubContent()
    check_value("Title reset releases the caption owned on the reused Video", true, m.nativeSubTrack = "" and m.video.subtitleTrack = "")
    check_value("Title reset does not change the global caption setting", "On", m.video.globalCaptionMode)
    m.nativeSubTrack = "old-title-caption"
    m.video.subtitleTrack = "independent-caption"
    ResetSubContent()
    check_value("Title reset does not erase a different renderer track", "independent-caption", m.video.subtitleTrack)
end sub

function ReadCycleTransport() as String
    return "cyclesub"
end function
sub ShowOSD()
end sub
sub CheckCaptionModeOwnership()
    ResetSubContent()
    m.osdMode = "vod"
    m.menuOpen = false
    m.vodSourceInstalled = true
    m.video = {position:0.75, HasField:FixtureHasCaptionField, subtitleTrack:"", globalCaptionMode:"Off", availableSubtitleTracks:[{TrackName:"native-owner",Language:"es"}]}
    m.vodSubs = [{lang:"es",url:"cycle.srt"}]
    m.nextSubtitleTask = {ObserveField:ObserveFixtureCues, UnobserveField:StopObserving, observeAccepted:true}
    ApplySubChoice({kind:"native",trackId:"native-owner",label:"Español"})
    m.probeTask = {control:"RUN"}
    OnTransport({GetData:ReadCycleTransport})
    check_value("Cycling cannot load a title caption while a VOD probe owns the attempt", true, m.srtTask = invalid and m.subLangIdx = -1 and m.nativeSubTrack = "native-owner")
    m.probeTask = invalid
    m.subLangIdx = -1
    OnTransport({GetData:ReadCycleTransport})
    check_value("Switching to SRT through transport closes the native caption mode", true, m.srtTask <> invalid and m.subLangIdx = 0 and m.nativeSubTrack = "" and m.video.subtitleTrack = "" and m.video.globalCaptionMode = "Off")
    OnTransport({GetData:ReadCycleTransport})
    check_value("Cycling past the SRT still retires its Task", true, m.srtTask = invalid and m.subLangIdx = -1 and not m.subGroup.visible)
end sub


sub CheckNativeAndExternalRoster()
    ResetSubContent()
    m.video = {position:0.75, HasField:FixtureHasCaptionField, subtitleTrack:"", globalCaptionMode:"Off", availableSubtitleTracks:[{TrackName:"cc1",Language:"en"}]}
    CycleSub()
    check_value("Caption shortcut selects a native-only track", true, m.nativeSubTrack = "cc1" and m.video.subtitleTrack = "cc1" and m.video.globalCaptionMode = "On")
    ' El doble representa la confirmación asíncrona del Video nativo.
    m.video.currentSubtitleTrack = "cc1"
    CycleSub()
    check_value("Cycling a native track turns captions off", true, m.nativeSubTrack = "" and m.video.subtitleTrack = "" and m.video.globalCaptionMode = "Off")
    m.vodSubs = [{lang:"es",url:"cycle.srt"}]
    m.nextSubtitleTask = {ObserveField:ObserveFixtureCues, UnobserveField:StopObserving, observeAccepted:true}
    CycleSub()
    CycleSub()
    check_value("Cycling moves from external SRT to native captions", true, m.srtTask = invalid and m.nativeSubTrack = "cc1" and m.video.subtitleTrack = "cc1")
    CycleSub()
    m.nextSubtitleTask = invalid
    ApplySubChoice({kind:"srt",idx:0,url:"cycle.srt",label:"Español"})
    check_value("Failed SRT start is not retained as selected", -1, m.subLangIdx)
    owned = {url:"cycle.srt", isSameNode:SameTask, UnobserveField:StopObserving}
    m.subLangIdx = 0
    m.srtTask = owned
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:owned, cues:[]})
    check_value("An empty owned SRT is not retained as selected", -1, m.subLangIdx)
end sub

sub RenderPlayerMenu()
    m.menuRefreshes++
end sub

sub CheckCacheMenuRefresh()
    ResetSubContent()
    m.menuOpen = true
    m.menuRefreshes = 0
    m.subLangIdx = 0
    m.video.position = 0.75
    m.nextSubtitleTask = invalid
    ' Poblar mediante el callback dueño, no saltarse la política de caché.
    m.menuOpen = false
    DeliverSubtitleCacheFixture("owned.srt",[{s:0.5,e:1.0,t:"Cached cue"}])
    m.menuOpen = true
    LoadSub("owned.srt")
    check_value("Cached SRT refreshes an open menu at fractional playhead", true, m.menuRefreshes = 1 and m.subLabel.text = "Cached cue" and m.srtTask = invalid)
    m.menuOpen = false
    before = m.menuRefreshes
    LoadSub("owned.srt")
    check_value("Cached SRT does not redraw a closed menu", true, m.menuRefreshes = before and m.subLabel.text = "Cached cue")
    m.menuOpen = true
    m.subLangIdx = 1
    before = m.menuRefreshes
    LoadSub("missing.srt")
    check_value("Missing task clears pending choice in open menu", true, m.menuRefreshes = before + 1 and m.subLangIdx = -1 and not m.subGroup.visible)
    m.nextSubtitleTask = {ObserveField:ObserveFixtureCues, observeAccepted:false}
    m.subLangIdx = 1
    before = m.menuRefreshes
    LoadSub("rejected.srt")
    check_value("Rejected observer clears pending choice in open menu", true, m.menuRefreshes = before + 1 and m.subLangIdx = -1 and m.srtTask = invalid)
end sub

sub CheckSubtitleDuringSourceRecovery()
    ResetSubContent()
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.subLangIdx = 0
    m.video.position = 0.75
    m.subOffset = 0
    owned = {url:"same.srt",IsSameNode:SameTask,UnobserveField:StopObserving,resultCode:"ready"}
    m.srtTask = owned
    cues = [{s:0.5,e:1.0,t:"Earlier position"},{s:2.0,e:3.0,t:"Current position"}]
    OnSrtParsed({GetRoSGNode:ReadNode,GetData:ReadCues,node:owned,cues:cues})
    check_value("Recovery may cache selected cues but cannot project retained old position", true, m.subCache.Count() = 1 and m.subLangIdx = 0 and m.subLabel.text = "" and m.subShadow.text = "" and not m.subGroup.visible)
    m.vodSourceInstalled = true
    m.vodIgnoreTerminal = false
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video.position = 2.5
    RenderSubAt(SubtitlePosition())
    check_value("Owned successor position resumes existing cue list", true, m.subLabel.text = "Current position" and m.subShadow.text = "Current position" and m.subGroup.visible)
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    RenderSubAt(SubtitlePosition())
    check_value("Terminal source cannot retain a displayed cue", true, m.subLabel.text = "" and m.subShadow.text = "" and not m.subGroup.visible)
end sub


sub CheckSubtitleDuringPendingSeek()
    ResetSubContent()
    m.osdMode = "vod"
    m.vodIgnoreTerminal = false
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodGen = 8
    m.audioMenuPlaybackSerial = 3
    m.top = {vodContentId:"new-title",vodSeriesContentId:""}
    m.rendererVodTitle = "new-title"
    m.rendererVodSeries = ""
    m.subOffset = 0
    m.subLangIdx = 0
    m.video.position = 0.75
    m.pendingVodSeek = 2.5
    owned = {url:"seek.srt",IsSameNode:SameTask,UnobserveField:StopObserving,resultCode:"ready"}
    m.srtTask = owned
    cues = [{s:0.5,e:1.0,t:"Old position"},{s:2.0,e:3.0,t:"New position"}]
    OnSrtParsed({GetRoSGNode:ReadNode,GetData:ReadCues,node:owned,cues:cues})
    check_value("Queued resume keeps cues but not the pre-seek caption", true, m.subCache.Count() = 1 and not m.subGroup.visible and m.subLabel.text = "" and m.subShadow.text = "")
    m.pendingVodSeek = 0
    m.vodStartupSeekAnchor = 2.5
    LoadSub("seek.srt")
    check_value("A cache hit during unconfirmed startup seek hides the old cue", true, not m.subGroup.visible and m.subLabel.text = "")
    m.vodStartupSeekAnchor = invalid
    m.video.position = 2.5
    RenderSubAt(SubtitlePosition())
    check_value("After seek completes the owned position restores the cues", true, m.subGroup.visible and m.subLabel.text = "New position")
    m.video.position = 0.75
    m.vodManualSeek = {generation:8,attempt:3,target:2.5}
    RenderSubAt(SubtitlePosition())
    check_value("Current manual seek hides the pre-seek cue", true, not m.subGroup.visible and m.subLabel.text = "" and m.subShadow.text = "")
    m.vodManualSeek = invalid
    m.vodRetrySeek = {generation:8,attempt:3,position:2.5}
    RenderSubAt(SubtitlePosition())
    check_value("Current retry seek hides the retained position", true, not m.subGroup.visible and m.subLabel.text = "")
    m.vodRetrySeek = {generation:7,attempt:2,position:2.5}
    m.vodManualSeek = {generation:8,attempt:2,target:2.5}
    RenderSubAt(SubtitlePosition())
    check_value("Retired manual and retry owners do not suppress the current clock", true, m.subGroup.visible and m.subLabel.text = "Old position")
    m.vodRetrySeek = invalid
    m.vodManualSeek = invalid
    m.rendererVodTitle = "retired-title"
    RenderSubAt(SubtitlePosition())
    check_value("Retired title renderer cannot project an old cue", true, not m.subGroup.visible and m.subLabel.text = "")
    m.rendererVodTitle = "new-title"
    m.video.position = 2.5
    RenderSubAt(SubtitlePosition())
    check_value("Owned replacement renderer displays only its current cue", true, m.subGroup.visible and m.subLabel.text = "New position")
end sub


sub DeliverSubtitleCacheFixture(url as String, cues as Object)
    m.subLangIdx = 0
    owned = {url:url,resultCode:"ready",IsSameNode:SameTask,UnobserveField:StopObserving}
    m.srtTask = owned
    OnSrtParsed({GetRoSGNode:ReadNode,GetData:ReadCues,node:owned,cues:cues})
end sub

sub PrepareSubtitleCacheTask()
    m.nextSubtitleTask = {ObserveField:ObserveFixtureCues,IsSameNode:SameTask,UnobserveField:StopObserving,observeAccepted:true}
end sub

sub CheckSubtitleCacheBounds()
    ResetSubContent()
    m.menuOpen = false : m.osdMode = "" : m.video.position = 0.75
    m.fixtureSubtitleNow = 1000
    for index = 0 to 4
        title = "Track " + index.ToStr()
        DeliverSubtitleCacheFixture("cache-" + index.ToStr(),[{s:0.5,e:1.0,t:title}])
    end for
    check_value("Fifth subtitle evicts oldest complete cached track", true, m.subCache.Count() = 4 and not m.subCache.DoesExist("cache-0"))
    check_value("Cache eviction does not truncate or hide current cues", true, m.subCues.Count() = 1 and m.subLabel.text = "Track 4" and m.subGroup.visible)
    PrepareSubtitleCacheTask()
    LoadSub("cache-0")
    check_value("Evicted subtitle requires a fresh request", true, m.srtTask <> invalid and m.srtTask.url = "cache-0")

    ResetSubContent()
    m.fixtureSubtitleNow = 1000
    DeliverSubtitleCacheFixture("ttl",[{s:0.5,e:1.0,t:"TTL"}])
    m.fixtureSubtitleNow = 1119
    PrepareSubtitleCacheTask()
    LoadSub("ttl")
    check_value("Fresh exact entry is reusable before its deadline", true, m.srtTask = invalid and m.subLabel.text = "TTL")
    m.fixtureSubtitleNow = 1120
    LoadSub("ttl")
    check_value("Reuse does not extend subtitle entry expiry", true, m.srtTask <> invalid and not m.subCache.DoesExist("ttl"))

    ResetSubContent()
    m.fixtureSubtitleNow = 1000
    DeliverSubtitleCacheFixture("clock",[{s:0.5,e:1.0,t:"Clock"}])
    m.fixtureSubtitleNow = 999
    PrepareSubtitleCacheTask()
    LoadSub("clock")
    check_value("A reversed wall clock cannot extend cached lifetime", true, m.srtTask <> invalid and not m.subCache.DoesExist("clock"))

    ResetSubContent()
    m.fixtureSubtitleNow = invalid
    DeliverSubtitleCacheFixture("undated",[{s:0.5,e:1.0,t:"Undated"}])
    check_value("Unknown clock skips caching without losing active cues", true, m.subCache.Count() = 0 and m.subLabel.text = "Undated")

    ResetSubContent()
    m.fixtureSubtitleNow = 1000
    longText = String(140000,"x")
    DeliverSubtitleCacheFixture("large-a",[{s:0.5,e:1.0,t:longText}])
    DeliverSubtitleCacheFixture("large-b",[{s:0.5,e:1.0,t:longText}])
    check_value("Aggregate logical text budget evicts older track", true, m.subCache.Count() = 1 and not m.subCache.DoesExist("large-a") and Len(m.subCues[0].t) = 140000)
    tooLarge = String(262145,"z")
    DeliverSubtitleCacheFixture("oversize",[{s:0.5,e:1.0,t:tooLarge}])
    check_value("Oversized track is not cached and is not silently truncated", true, not m.subCache.DoesExist("oversize") and Len(m.subCues[0].t) = 262145)

    ResetSubContent()
    m.fixtureSubtitleNow = 1000
    many = []
    for index = 0 to 8192
        many.Push({s:0.5,e:1.0,t:"Cue"})
    end for
    DeliverSubtitleCacheFixture("many",many)
    check_value("Over-budget cues remain complete for the selected overlay", true, not m.subCache.DoesExist("many") and m.subCues.Count() = 8193 and m.subGroup.visible)
    ResetSubContent()
    check_value("Title retirement clears cache and active projection", true, m.subCache.Count() = 0 and m.subCues.Count() = 0 and not m.subGroup.visible)
end sub
