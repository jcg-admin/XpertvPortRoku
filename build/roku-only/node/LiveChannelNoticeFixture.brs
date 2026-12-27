function NoticeValue() as String
    return m.value
end function
function GetBackHint(name as String) as Dynamic
    return invalid
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub ClosePlayerMenu()
    m.menuChanges = m.menuChanges + 1
end sub
sub ResetSubContent()
end sub
sub RetireVodSelection()
end sub
sub SetPlaybackUiState(state as String)
end sub
function GetCachedSlb() as Object
    return {}
end function
function Api_OpTask(operation as String, request as Object) as Dynamic
    m.planned.Push({code:request.channelCode, column:request.columnId})
    return invalid
end function
sub Main()
    m.failures = 0
    m.top = {channelCode:"fixture-B",requestGeneration:9,columnId:37,channelName:"B",FindNode:GetBackHint}
    m.vodGen = 3
    m.playGeneration = 1
    m.video = {content:{}}
    m.osd = {}
    m.liveOsdTitle = {}
    m.liveOsdCategory = {}
    m.liveOsdLogo = {}
    m.osdTitle = {}
    m.osdCategory = {}
    m.osdChNumber = {}
    m.osdLogo = {}
    m.liveBadge = {}
    m.liveBadgeLbl = {}
    m.directoBadge = {}
    m.directoLbl = {}
    m.progressFill = {}
    m.planned = []
    m.menuChanges = 0
    OnChannelCodeSet({GetData:NoticeValue,value:"fixture-A"})
    check_value("Superseded Live notice cannot plan an old channel", 0, m.planned.Count())
    check_value("Superseded Live notice cannot stop or close the active playback", true, m.menuChanges = 0 and m.video.content <> invalid)
    m.planned = []
    OnChannelCodeSet({GetData:NoticeValue,value:"fixture-B"})
    check_value("Current Live notice uses matching channel and metadata", "fixture-B:37", m.planned[0].code + ":" + m.planned[0].column.ToStr())
    check_value("Current request keeps its own playback generation", 9, m.liveGen)
    print "FAILURES="; m.failures.ToStr()
end sub
