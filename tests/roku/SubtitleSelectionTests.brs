function LangName(code as String) as String
    return code
end function
function FixtureHasField(field as String) as Boolean
    return m.DoesExist(field)
end function
function FixtureTask() as Object
    return m.nextTask
end function
function ObserveFixture(field as String, handler as String) as Boolean
    return true
end function
sub UnobserveFixture(field as String)
    m.detached = true
end sub
function SameFixture(other as Object) as Boolean
    return other.identity = m.identity
end function
function FixtureSource() as Dynamic
    return m.source
end function
function FixtureResult() as Dynamic
    return m.cues
end function
sub FlashAV(message as String)
    m.notice = message
end sub
sub RenderPlayerMenu()
    m.menuRefreshes++
end sub
sub Main()
    m.failures = 0
    m.video = {position:1.5, subtitleTrack:"", globalCaptionMode:"Off", HasField:FixtureHasField}
    m.vodSubs = [{lang:"es",url:"https://synthetic.invalid/a.srt"},{lang:"es",url:"https://synthetic.invalid/b.srt"}]
    m.subLangIdx = -1
    m.subCache = CreateSubtitleCache()
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subGroup = {visible:false}
    m.subOffset = 0
    choices = GetSubChoices()
    check_value("Identical language labels distinguish independent external tracks", true, choices[1].label <> choices[2].label)
    check_value("Distinct external labels never reveal source addresses", true, Instr(1,choices[1].label,"synthetic") = 0 and Instr(1,choices[2].label,"synthetic") = 0)
    oldTask = {identity:"old", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture}
    nextTask = {identity:"next", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture}
    m.nextTask = oldTask
    m.osdMode = "vod"
    ApplySubChoice(choices[1])
    check_value("Subtitle request reports loading rather than claiming display", true, Instr(1,m.notice,"Cargando subtítulos:") = 1)
    choices = GetSubChoices()
    check_value("Pending selection is distinguished from an active cue roster", true, choices[1].pending = true and not m.subGroup.visible)
    m.nextTask = nextTask
    ApplySubChoice(choices[2])
    m.menuOpen = true
    m.menuRefreshes = 0
    oldTask.resultCode = "ready"
    cue = [{s:1.0,e:2.0,t:"Texto segundo"}]
    OnSrtParsed({GetRoSGNode:FixtureSource, GetData:FixtureResult, source:oldTask, cues:cue})
    check_value("Retired subtitle cannot fill cache or display", true, m.srtTask.identity = "next" and not m.subGroup.visible and m.subCache.Count() = 0)
    nextTask.resultCode = "access_denied"
    OnSrtParsed({GetRoSGNode:FixtureSource, GetData:FixtureResult, source:nextTask, cues:cue})
    check_value("A denied completion cannot publish otherwise valid captions", true, m.subLangIdx = -1 and not m.subGroup.visible and m.subCache.Count() = 0)
    check_value("Denied completion reports a sanitized error and refresh", true, m.notice = "El servidor no autorizó los subtítulos" and m.menuRefreshes = 1)
    m.nextTask = {identity:"valid", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture, resultCode:"ready"}
    ApplySubChoice(GetSubChoices()[2])
    nextTask = m.srtTask
    OnSrtParsed({GetRoSGNode:FixtureSource, GetData:FixtureResult, source:nextTask, cues:cue})
    choices = GetSubChoices()
    check_value("Owned successful completion becomes ready with actual overlay text", true, choices[2].pending = false and choices[2].active = true and m.subGroup.visible and m.subLabel.text = "Texto segundo")
    check_value("Refresh reflects ready selection without changing playback position", true, m.menuRefreshes = 2 and m.video.position = 1.5 and m.notice = "Subtítulos preparados")
    if CheckTerminalCaptionOwnership() then CheckTerminalSubtitles()
    if CheckBoxedSubtitleIndex() then CheckSubtitleIndexRepresentations()
    print "FAILURES=";m.failures
end sub

sub CheckTerminalSubtitles()
    selected = GetSubChoices()[2]
    ' Un Video terminal aún puede mantener campos y su contenido anterior.
    for each terminal in ["PLAYBACK_FAILED", "PLAYBACK_FINISHED", "PLAYBACK_CANCELLED"]
        m.vodPlaybackState = "PLAYBACK_PLAYING"
        m.nextTask = {identity:"pending", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture, resultCode:"ready"}
        m.subCache = CreateSubtitleCache()
        m.subCachePolicy = invalid
        ApplySubChoice(selected)
        pending = m.srtTask
        m.vodPlaybackState = terminal
        m.notice = "terminal"
        OnSrtParsed({GetRoSGNode:FixtureSource, GetData:FixtureResult, source:pending, cues:[{s:1.0,e:2.0,t:"Retired"}]})
        check_value(terminal + " rejects completion", true, m.srtTask = invalid and m.subCache.Count() = 0 and not m.subGroup.visible and m.notice = "terminal")
        m.nextTask = {identity:"forbidden", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture}
        ApplySubChoice(selected)
        check_value(terminal + " rejects track request", true, m.srtTask = invalid and m.notice = "terminal")
        m.video.availableSubtitleTracks = [{TrackName:"cc",Language:"en"}]
        m.notice = "terminal"
        ApplySubChoice({kind:"native",trackId:"cc",label:"English"})
        check_value(terminal + " rejects native track", true, m.video.subtitleTrack = "" and m.notice = "terminal")
        m.notice = "terminal"
        CycleSub()
        check_value(terminal + " ignores cycle shortcut", "terminal", m.notice)
        check_value(terminal + " hides stale roster", 1, GetSubChoices().Count())
        m.video.availableSubtitleTracks = []
        m.video.subtitleTrack = ""
        m.video.globalCaptionMode = "Off"
        m.nativeSubTrack = ""
    end for
    if CheckRendererCaptionRace() then CheckRendererTerminalSubtitles(selected)
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video.state = "playing"
    m.subCache = CreateSubtitleCache()
    m.subCachePolicy = invalid
    m.nextTask = {identity:"current", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture}
    ApplySubChoice(selected)
    check_value("Current source still starts subtitle request", true, m.srtTask <> invalid)
end sub

sub CheckRendererTerminalSubtitles(selected as Object)
    ' El campo Video.state puede adelantarse a OnVideoState en la cola.
    for each rendererState in ["error","finished"]
        m.vodPlaybackState = "PLAYBACK_PLAYING"
        m.video.state = "playing"
        m.subCache = CreateSubtitleCache()
        m.subCachePolicy = invalid
        m.nextTask = {identity:"race", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture, resultCode:"ready"}
        ApplySubChoice(selected)
        pending = m.srtTask
        m.video.state = rendererState
        m.notice = "terminal"
        OnSrtParsed({GetRoSGNode:FixtureSource, GetData:FixtureResult, source:pending, cues:[{s:1.0,e:2.0,t:"Retired"}]})
        check_value(rendererState + " queued completion is rejected", true, m.srtTask = invalid and m.subCache.Count() = 0 and not m.subGroup.visible and m.notice = "terminal")
        m.nextTask = {identity:"forbidden", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture}
        ApplySubChoice(selected)
        check_value(rendererState + " queued request is rejected", true, m.srtTask = invalid and m.notice = "terminal")
        m.video.availableSubtitleTracks = [{TrackName:"cc",Language:"en"}]
        m.notice = "terminal"
        ApplySubChoice({kind:"native",trackId:"cc",label:"English"})
        check_value(rendererState + " queued native request is rejected", true, m.video.subtitleTrack = "" and m.notice = "terminal")
        m.notice = "terminal"
        CycleSub()
        check_value(rendererState + " queued cycle is rejected", "terminal", m.notice)
        check_value(rendererState + " queued roster is hidden", 1, GetSubChoices().Count())
        m.video.availableSubtitleTracks = []
        m.video.subtitleTrack = ""
        m.video.globalCaptionMode = "Off"
        m.nativeSubTrack = ""
    end for
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video.state = "playing"
    m.subCache = CreateSubtitleCache()
    m.subCachePolicy = invalid
    m.nextTask = {identity:"recovery", ObserveField:ObserveFixture, UnobserveField:UnobserveFixture, IsSameNode:SameFixture, resultCode:"ready"}
    ApplySubChoice(selected)
    pending = m.srtTask
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.state = "error"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    OnSrtParsed({GetRoSGNode:FixtureSource, GetData:FixtureResult, source:pending, cues:[{s:1.0,e:2.0,t:"Retained"}]})
    check_value("Same title recovery retains cues without projecting old clock", true, m.srtTask = invalid and m.subCache.Count() = 1 and m.subCues.Count() = 1 and not m.subGroup.visible)
    m.vodIgnoreTerminal = false
    m.vodSourceInstalled = true
end sub

sub CheckSubtitleIndexRepresentations()
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.video.state="playing"
    m.video.position=1.5
    m.vodSubs=[{lang:"es",url:"https://synthetic.invalid/one.srt"},{lang:"en",url:"https://synthetic.invalid/two.srt"}]
    m.nextTask={identity:"boxed",ObserveField:ObserveFixture,UnobserveField:UnobserveFixture,IsSameNode:SameFixture,resultCode:"ready"}
    boxed=CreateObject("roInt"):boxed.SetInt(1)
    ApplySubChoice({kind:"srt",idx:boxed,url:m.vodSubs[1].url,label:"English"})
    check_value("Boxed SRT index selects the current resource",true,m.srtTask<>invalid and m.srtTask.identity="boxed" and m.subLangIdx=1 and Type(m.subLangIdx)="Integer")
    for each bad in [-1,2,"1",1.0,true,{}]
        ApplySubChoice({kind:"srt",idx:bad,url:m.vodSubs[1].url,label:"Invalid"})
    end for
    check_value("Malformed and out-of-range SRT indices preserve owned task",true,m.srtTask<>invalid and m.srtTask.identity="boxed" and m.subLangIdx=1)
    ApplySubChoice({kind:"srt",idx:boxed,url:m.vodSubs[0].url,label:"Stale"})
    check_value("Boxed stale resource cannot replace current SRT",true,m.srtTask<>invalid and m.srtTask.identity="boxed" and m.video.position=1.5)
    longIndex=0&
    m.nextTask={identity:"long",ObserveField:ObserveFixture,UnobserveField:UnobserveFixture,IsSameNode:SameFixture,resultCode:"ready"}
    ApplySubChoice({kind:"srt",idx:longIndex,url:m.vodSubs[0].url,label:"Spanish"})
    check_value("Existing bounded LongInteger SRT index remains valid",true,m.srtTask<>invalid and m.srtTask.identity="long" and m.subLangIdx=0)
end sub
