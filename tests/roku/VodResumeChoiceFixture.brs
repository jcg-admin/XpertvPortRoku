function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ReadVodWatchPosition(contentId as Dynamic, seriesId as Dynamic) as Dynamic
    if contentId = "episode" and seriesId = "season" then return 81
    return invalid
end function
function FakeResumeDialog() as Object
    m.dialogCount++
    return {id:m.dialogCount, ObserveField:ResumeObserve, UnobserveField:ResumeUnobserve, IsSameNode:ResumeSame}
end function
function ResumeObserve(field as String, callback as String) as Boolean
    return true
end function
sub ResumeUnobserve(field as String)
end sub
function ResumeSame(node as Object) as Boolean
    return m.id = node.id
end function
function ResumeScene() as Object
    return m.scene
end function
sub ResumeFocus(value as Boolean)
end sub
function ResumeEventNode() as Object
    return m.node
end function
function ResumeEventField() as String
    return "buttonSelected"
end function
function ResumeEventData() as Integer
    return m.selected
end function
function ResumeEvent(node as Object, selected as Integer) as Object
    return {node:node, selected:selected, GetRoSGNode:ResumeEventNode, GetField:ResumeEventField, GetData:ResumeEventData}
end function
sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.starts++
    m.sent = retry
end sub
sub Main()
    m.failures = 0
    request = {mode:"resume",contentId:"episode",seriesId:"season",position:81}
    check_value("Exact explicit request resolves saved seconds", 81, ResolveExplicitVodResume(request,"episode","season"))
    check_value("Different title cannot consume earlier request", 0, ResolveExplicitVodResume(request,"other","season"))
    check_value("Different season cannot consume earlier request", 0, ResolveExplicitVodResume(request,"episode","other"))
    request.position = 82
    check_value("A changed record cannot consume stale choice", 0, ResolveExplicitVodResume(request,"episode","season"))
    request.position = 81
    request.mode = "retry"
    check_value("Retry is not explicit resume", 0, ResolveExplicitVodResume(request,"episode","season"))
    m.vodDetailItem = {contentId:"episode"}
    m.vodDetailSeries = {contentId:"parent"}
    m.vodEpisodeParentId = "season"
    m.vodDetailMode = "episode"
    m.vodDetailOverlay = {visible:true}
    m.top = {scene:{},GetScene:ResumeScene,SetFocus:ResumeFocus}
    m.NAV = [{id:"series"}]
    m.navIdx = 0
    m.starts = 0
    m.dialogCount = 0
    StartVodDetailPlayback("choose")
    first = m.vodDetailWarning
    check_value("Stored progress offers choice without starting", true, m.starts = 0 and first.buttons[0] = "Continuar viendo" and first.buttons[1] = "Reproducir desde el principio")
    OnVodResumeChoice(ResumeEvent(first,0))
    check_value("Continue sends one title-scoped request", true, m.starts = 1 and m.sent.mode = "resume" and m.sent.seriesId = "season" and m.sent.position = 81)
    OnVodResumeChoice(ResumeEvent(first,0))
    check_value("Repeated callback cannot start twice", 1, m.starts)
    m.vodDetailOverlay.visible = true
    StartVodDetailPlayback("choose")
    OnVodResumeChoice(ResumeEvent(m.vodDetailWarning,1))
    check_value("Restart sends no resume request", true, m.starts = 2 and m.sent = invalid)
    m.vodDetailOverlay.visible = true
    StartVodDetailPlayback("choose")
    old = m.vodDetailWarning
    m.vodDetailItem = {contentId:"other"}
    OnVodResumeChoice(ResumeEvent(old,0))
    check_value("Changing title revokes earlier choice", 2, m.starts)
    print "FAILURES=";m.failures
end sub
