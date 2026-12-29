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
    print "FAILURES=";m.failures
end sub
