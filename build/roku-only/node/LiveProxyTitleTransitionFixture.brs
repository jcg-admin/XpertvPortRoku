sub IgnoreProxyRemoval(field as String)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function IsValidStr(value as String) as Boolean
    return value <> ""
end function
function Owner() as Object
    return m.node
end function
function Ready() as Boolean
    return true
end function
function Selection() as String
    return m.title
end function
function SameTask(other as Object) as Boolean
    return m.tag = other.tag
end function
function FindFixtureNode(name as String) as Dynamic
    return invalid
end function
function PROXY_PORT() as Integer
    return 8765
end function
sub ClosePlayerMenu()
end sub
sub ResetSubContent()
end sub
sub RetireVodSelection()
end sub
sub ClearPlaybackError()
end sub
sub ApplyVodCoverUrls(urls as Dynamic)
end sub
sub SetVodPlaybackState(value as String)
end sub
sub SetPlaybackUiState(value as String)
end sub
function GetCachedSlb() as Dynamic
    return {}
end function
function Api_OpTask(operation as String, arguments as Object) as Dynamic
    m.requestedTitles.Push(arguments.contentId)
    return invalid
end function
sub PlayUrl(url as String, headers as Dynamic)
    m.opens = m.opens + 1
end sub
sub Main()
    m.failures = 0
    m.liveGen = 11
    m.vodGen = 8
    m.opens = 0
    m.osdMode = "live"
    m.top = {FindNode:FindFixtureNode, vodContentId:"synthetic-current"}
    m.requestedTitles = []
    m.video = {content:{}}
    m.liveOsd = {}
    m.osdTitle = {}
    m.osdCategory = {}
    m.osdProgram = {}
    m.osdChNumber = {}
    m.osdLogo = {}
    m.liveBadge = {}
    m.liveBadgeLbl = {}
    m.directoBadge = {}
    m.directoLbl = {}
    m.progressFill = {}
    m.lastDirectUrl = "fixture-old-live"
    retired = {tag:"old-live-proxy", generation:11, control:"RUN", IsSameNode:SameTask,UnobserveField:IgnoreProxyRemoval}
    m.proxyTask = retired
    readyEvent = {node:retired, GetRoSGNode:Owner, GetData:Ready}
    OnProxyReady(readyEvent)
    m.opens = 0
    OnVodContentSet({GetData:Selection, title:"synthetic-current"})
    check_value("Selecting a VOD title retires and stops its former Live proxy", true, m.proxyTask = invalid and retired.control = "STOP")
    OnProxyReady(readyEvent)
    check_value("Retired Live ready cannot start playback during VOD selection", 0, m.opens)
    OnProxyError(readyEvent)
    check_value("Retired Live error cannot start the old direct source", 0, m.opens)
    check_value("VOD mode still becomes active", "vod", m.osdMode)
    check_value("VOD selection still advances its own generation", 9, m.vodGen)
    check_value("Current VOD selection initiates only the selected title", true, m.requestedTitles.Count() = 1 and m.requestedTitles[0] = "synthetic-current")
    m.video.content = {title:"current"}
    m.video.control = "play"
    OnVodContentSet({GetData:Selection, title:"synthetic-retired"})
    check_value("Retired VOD selection cannot stop or replace current playback", true, m.vodGen = 9 and m.requestedTitles.Count() = 1 and m.video.control = "play" and m.video.content <> invalid)
    m.top.vodContentId = ""
    generation = m.vodGen
    previousRequests = m.requestedTitles.Count()
    OnVodContentSet({GetData:Selection, title:"synthetic-current"})
    check_value("A cleared selection rejects its pending title notification", true, m.vodGen = generation and m.requestedTitles.Count() = previousRequests)
    print "FAILURES="; m.failures.ToStr()
end sub
