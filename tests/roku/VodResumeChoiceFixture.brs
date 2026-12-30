function FakeResumePreferenceRegistry() as Object
    return {resumePreference:m.resumePreference, Exists:ResumePreferenceExists, Read:ResumePreferenceRead}
end function
function ResumePreferenceExists(key as String) as Boolean
    return m.resumePreference <> invalid
end function
function ResumePreferenceRead(key as String) as Dynamic
    return m.resumePreference
end function
function IsHomeShelf(kind = "" as String) as Boolean
    return false
end function
function CurrentWatchScope() as Dynamic
    return m.scope
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ReadVodWatchPosition(contentId as Dynamic, seriesId as Dynamic) as Dynamic
    if contentId = "episode" and seriesId = "season" then return 81
    return invalid
end function
function FakeResumeDialog() as Object
    if m.refuseAllocation = true then return invalid
    m.dialogCount++
    return {id:m.dialogCount, denied:m.denied, observed:[], removed:[], ObserveField:ResumeObserve, UnobserveField:ResumeUnobserve, IsSameNode:ResumeSame}
end function
function ResumeObserve(field as String, callback as String) as Boolean
    m.observed.Push({field:field, callback:callback})
    return m.denied <> field
end function
sub ResumeUnobserve(field as String)
    m.removed.Push(field)
end sub
function ResumeSame(node as Object) as Boolean
    return m.id = node.id
end function
function ResumeScene() as Object
    return m.scene
end function
sub ResumeFocus(value as Boolean)
    m.focused = value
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
    m.scope = "scope-fixture-a"
    request = {mode:"resume",scope:m.scope,contentId:"episode",seriesId:"season",position:81}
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
    m.denied = ""
    StartVodDetailPlayback("choose")
    first = m.vodDetailWarning
    check_value("Stored progress offers choice without starting", true, m.starts = 0 and first.buttons[0] = "Continuar viendo" and first.buttons[1] = "Reproducir desde el principio")
    check_value("Only the containing Scene owns the native dialog", true, m.top.scene.dialog.IsSameNode(first) and first.observed.Count() = 2)
    OnVodResumeChoice(ResumeEvent(first,0))
    check_value("Retirement removes both field observers before closure", true, first.removed.Count() = 2 and first.removed[0] = "buttonSelected" and first.removed[1] = "wasClosed" and first.close and m.vodDetailWarning = invalid and m.vodResumeChoice = invalid)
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
    m.vodDetailItem = {contentId:"episode"}
    m.vodDetailOverlay.visible = true
    StartVodDetailPlayback("choose")
    obsolete = m.vodDetailWarning
    StartVodDetailPlayback("choose")
    successor = m.vodDetailWarning
    check_value("Replacement retires both old observers", true, obsolete.removed.Count() = 2 and obsolete.close and not successor.IsSameNode(obsolete))
    OnVodResumeChoice(ResumeEvent(obsolete,0))
    check_value("Retired callback cannot consume successor", true, m.starts = 2 and m.vodDetailWarning.IsSameNode(successor))
    RetireVodDetailWarning()
    check_value("Explicit retirement clears successor observers", true, successor.removed.Count() = 2 and successor.close and m.vodDetailWarning = invalid)
    m.denied = "wasClosed"
    m.vodResumeHint = {text:""}
    StartVodDetailPlayback("choose")
    check_value("Observer registration failure cannot publish an unowned dialog", true, m.starts = 2 and m.vodDetailWarning = invalid and m.vodResumeChoice = invalid and m.top.scene.dialog.IsSameNode(successor))
    check_value("Unavailable chooser keeps detail, focus and feedback", true, m.vodDetailOverlay.visible and m.top.focused = true and m.vodResumeHint.text = "No se pudo mostrar la opción. OK: reintentar")
    m.vodDetailOverlay.visible = true
    m.denied = ""
    StartVodDetailPlayback("choose")
    check_value("Retry offers chooser again and clears notice", true, m.starts = 2 and m.vodDetailWarning <> invalid and m.vodResumeHint.text = "OK Reproducir  ·  Atrás Regresar")
    RetireVodDetailWarning()
    m.refuseAllocation = true
    StartVodDetailPlayback("choose")
    check_value("Unavailable dialog allocation cannot restart saved content", true, m.starts = 2 and m.vodDetailOverlay.visible and m.vodDetailWarning = invalid)
    m.refuseAllocation = false
    m.top.scene = invalid
    StartVodDetailPlayback("choose")
    check_value("Unavailable containing Scene cannot restart saved content", true, m.starts = 2 and m.vodDetailOverlay.visible and m.vodDetailWarning = invalid)
    m.vodDetailItem = {contentId:"other"}
    StartVodDetailPlayback("choose")
    check_value("No saved progress still starts normally", true, m.starts = 3 and m.sent = invalid and not m.vodDetailOverlay.visible)
    m.scope = "scope-fixture-a"
    m.vodDetailItem = {contentId:"episode"}
    m.vodDetailOverlay.visible = true
    m.refuseAllocation = false
    m.denied = ""
    m.top.scene = {}
    StartVodDetailPlayback("choose")
    stale = m.vodDetailWarning
    before = m.starts
    m.scope = "scope-fixture-b"
    OnVodResumeChoice(ResumeEvent(stale,0))
    check_value("Account change rejects old dialog even for same position", true, m.starts = before and m.vodDetailWarning = invalid)
    request.mode = "resume"
    check_value("Account change rejects earlier explicit request", 0, ResolveExplicitVodResume(request,"episode","season"))
    m.scope = "scope-fixture-a"
    m.vodDetailOverlay.visible = true
    m.resumePreference = "start"
    before = m.starts
    StartVodDetailPlayback("choose")
    first = m.vodDetailWarning
    check_value("Preferred start is presented first without starting",true,m.starts = before and first.buttons[0] = "Reproducir desde el principio" and first.buttons[1] = "Continuar viendo")
    m.resumePreference = "resume"
    OnVodResumeChoice(ResumeEvent(first,1))
    check_value("Opened dialogue retains the meaning of its selected index",true,m.starts = before + 1 and m.sent <> invalid)
    m.vodDetailOverlay.visible = true
    m.resumePreference = "start"
    StartVodDetailPlayback("choose")
    OnVodResumeChoice(ResumeEvent(m.vodDetailWarning,0))
    check_value("Explicit start never sends a resume request",true,m.starts = before + 2 and m.sent = invalid)
    m.vodDetailOverlay.visible = true
    StartVodDetailPlayback("choose")
    OnVodResumeChoice(ResumeEvent(m.vodDetailWarning,2))
    check_value("Cancellation starts nothing regardless of preference",true,m.starts = before + 2 and m.vodDetailOverlay.visible)
    print "FAILURES=";m.failures
end sub
