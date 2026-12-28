function SafeStr(value as Dynamic) as String
    if Type(value) = "String" then return value
    return ""
end function
function IsValidStr(value as Dynamic) as Boolean
    return SafeStr(value) <> ""
end function
sub RetireProxyForVod()
end sub
sub ClosePlayerMenu()
end sub
sub ResetSubContent()
end sub
sub RetireVodSelection()
end sub
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub ClearPlaybackError()
end sub
sub SetPlaybackUiState(state as String)
    m.projectedState = state
end sub
sub ApplyVodCoverUrls(value as Dynamic)
end sub
function GetCachedSlb() as Dynamic
    return m.cached
end function
function FindHint(name as String) as Dynamic
    return invalid
end function
function ContentId() as String
    return "movie"
end function
function WatchField(fieldName as String, callback as String) as Boolean
    m.watched.Push(fieldName)
    return fieldName <> m.rejectField
end function
sub UnwatchField(fieldName as String)
    m.removed.Push(fieldName)
end sub
function PortalTask(rejectField as String) as Object
    return {rejectField:rejectField, watched:[], removed:[], ObserveField:WatchField, UnobserveField:UnwatchField, control:""}
end function
function Api_OpTask(operation as String, args as Object) as Dynamic
    if operation = "slbInfo" then return m.cdn
    m.operation = operation
    m.arguments = args
    return m.licence
end function
sub SetStartupFixture(cdn as Dynamic, licence as Dynamic)
    m.top = {vodContentId:"movie", vodSeriesContentId:"", FindNode:FindHint}
    m.osdTitle = {}
    m.osdCategory = {}
    m.osdProgram = {}
    m.osdChNumber = {}
    m.osdLogo = {}
    m.liveOsd = {}
    m.liveBadge = {}
    m.liveBadgeLbl = {}
    m.directoBadge = {}
    m.directoLbl = {}
    m.progressFill = {}
    m.video = invalid
    m.vodGen = 7
    m.slbTask = invalid
    m.licTask = invalid
    m.cached = invalid
    m.cdn = cdn
    m.licence = licence
    m.operation = ""
end sub
sub Main()
    m.failures = 0
    event = {GetData:ContentId}
    SetStartupFixture(PortalTask("rawResp"), PortalTask(""))
    OnVodContentSet(event)
    check_value("CDN observer failure stops preparation before licence", true, m.top.state = "error" and m.slbTask = invalid and m.cdn.control = "STOP" and m.operation = "")
    SetStartupFixture(PortalTask(""), PortalTask("error"))
    OnVodContentSet(event)
    check_value("Partial licence observer failure retires both producers", true, m.top.state = "error" and m.slbTask = invalid and m.licTask = invalid and m.cdn.control = "STOP" and m.licence.control = "STOP" and m.licence.removed.Count() = 2)
    SetStartupFixture(PortalTask(""), invalid)
    OnVodContentSet(event)
    check_value("Missing licence task retires the prepared CDN task", true, m.top.state = "error" and m.slbTask = invalid and m.cdn.control = "STOP")
    SetStartupFixture(PortalTask(""), PortalTask(""))
    m.top.vodSeriesContentId = "series"
    OnVodContentSet(event)
    check_value("Valid episode retains generation and operation", true, m.operation = "playVodEp" and m.arguments.seriesContentId = "series" and m.cdn.generation = 8 and m.licence.generation = 8 and m.cdn.control = "RUN" and m.licence.control = "RUN")
    SetStartupFixture(PortalTask(""), PortalTask(""))
    m.cached = {cdn_list:[]}
    OnVodContentSet(event)
    check_value("Cached CDN keeps the movie operation and skips CDN task", true, m.operation = "playVod" and m.cdn.watched.Count() = 0 and m.licence.control = "RUN")
    SetStartupFixture(PortalTask(""), PortalTask(""))
    m.cached = {cdn_list:[]}
    retired = PortalTask("")
    retired.generation = 7
    m.slbTask = retired
    OnVodContentSet(event)
    check_value("A cached CDN cannot restart a retired request", true, retired.control = "STOP" and retired.removed.Count() = 2 and m.slbTask = invalid and m.licence.control = "RUN")
    if IncludePortalDeadline() then CheckPortalDeadline(event)
    CheckSelectionCompletion()
    print "FAILURES="; m.failures
end sub


function AddPortalTimerField(fieldName as String, fieldType as String, alwaysNotify as Boolean) as Boolean
    return true
end function
function SamePortalTimer(other as Object) as Boolean
    return m.fixtureTimerId = other.fixtureTimerId
end function
function MakePortalTimerFixture() as Dynamic
    if m.failTimerAllocation = true then return invalid
    m.timerSerial = m.timerSerial + 1
    timer = PortalTask("")
    timer.fixtureTimerId = m.timerSerial
    timer.IsSameNode = SamePortalTimer
    timer.AddField = AddPortalTimerField
    return timer
end function
function WatchdogSender() as Object
    return m.node
end function
sub DeliverDeadline(timer as Dynamic)
    if timer <> invalid then OnVodWatchdog({node:timer, GetRoSGNode:WatchdogSender})
end sub
sub EnablePortalDeadlineFixture()
    SetStartupFixture(PortalTask(""), PortalTask(""))
    m.vodWatchdogEnabled = true
    m.video = {content:invalid}
    m.audioMenuPlaybackSerial = 4
end sub
sub CheckPortalDeadline(event as Object)
    m.timerSerial = 0
    EnablePortalDeadlineFixture()
    OnVodContentSet(event)
    firstTimer = m.vodWatchTimer
    armed = false
    if firstTimer <> invalid then armed = firstTimer.watchKind = "portal" and firstTimer.duration = 72 and firstTimer.control = "start"
    check_value("Portal gets a deadline before Video has content", true, armed and m.cdn.control = "RUN" and m.licence.control = "RUN")
    DeliverDeadline(firstTimer)
    check_value("Missing Portal responses retire both requests and end loading", true, m.top.state = "error" and m.projectedState = "timeout" and m.top.lastErrorDetail = "vod_timeout_portal" and m.cdn.control = "STOP" and m.licence.control = "STOP")

    EnablePortalDeadlineFixture()
    OnVodContentSet(event)
    currentTimer = m.vodWatchTimer
    DeliverDeadline(firstTimer)
    stillCurrent = false
    if currentTimer <> invalid then stillCurrent = currentTimer.IsSameNode(m.vodWatchTimer)
    check_value("A retired Portal deadline cannot affect a new selection", true, stillCurrent and m.licence.control = "RUN")
    FailVodPortalSelection()
    DeliverDeadline(currentTimer)
    check_value("An explicit Portal failure retires its deadline", true, m.vodWatchTimer = invalid and m.projectedState = "error")

    EnablePortalDeadlineFixture()
    m.failTimerAllocation = true
    OnVodContentSet(event)
    check_value("Unbounded preparation is rejected before tasks run", true, m.top.state = "error" and m.cdn.control = "STOP" and m.licence.control = "STOP")
end sub
