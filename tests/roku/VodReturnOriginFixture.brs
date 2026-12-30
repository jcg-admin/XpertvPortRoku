function PlayerReturnCall(name as String, title as String, series as String) as Dynamic
    m.commitCount += 1
    m.commitBeforeStop = m.visible and m.control <> "stop"
    m.commitTitle = title
    m.commitSeries = series
    return true
end function
sub RecoveryCancel()
end sub
function IsCatAdult(category as Object) as Boolean
    return false
end function
sub RenderGrid()
    m.gridRenders += 1
end sub
sub RenderVodDetail()
    m.detailRenders += 1
    m.returnedAfterStop = m.player.control = "stop" and not m.player.visible
end sub
sub SetFocus(value as Boolean)
    m.focus = value
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub ArrangeHomeReturn()
    m.player = {visible:true,control:"",vodContentId:"episode",vodSeriesContentId:"season",CallFunc:PlayerReturnCall,commitCount:0}
    m.lastVodPlaybackItem = {contentId:"episode"}
    m.lastVodPlaybackSeriesMode = true
    m.lastVodPlaybackSeriesId = "season"
    m.vodDetailItem = {contentId:"episode"}
    m.vodDetailMode = "episode"
    m.vodDetailOverlay = {visible:false}
    m.content = {visible:false}
    m.rail = {visible:false}
    m.liveCatOverlay = {}
    m.categories = []
    m.catIdx = 0
    m.top = {SetFocus:SetFocus}
    m.detailRenders = 0
    m.gridRenders = 0
    m.closingPlayer = false
end sub
sub Main()
    m.failures = 0
    ArrangeHomeReturn()
    ClosePlayer()
    check_value("Owned detail commits exact title and season before STOP", true, m.player.commitCount = 1 and m.player.commitBeforeStop = true and m.player.commitTitle = "episode" and m.player.commitSeries = "season")
    check_value("Detail returns only after stop command and visibility retirement", true, m.detailRenders = 1 and m.returnedAfterStop and m.vodDetailOverlay.visible and m.top.focus and not m.content.visible)
    ClosePlayer()
    check_value("Repeated close cannot flush or render twice", true, m.player.commitCount = 1 and m.detailRenders = 1)
    ArrangeHomeReturn()
    m.player.vodSeriesContentId = "other"
    ClosePlayer()
    check_value("Different season never commits earlier origin", true, m.player.commitCount = 0 and m.player.control = "stop")
    ArrangeHomeReturn()
    m.vodDetailItem.contentId = "other"
    ClosePlayer()
    check_value("Changed detail cannot commit earlier title", true, m.player.commitCount = 0 and m.player.control = "stop")
    print "FAILURES="; m.failures
end sub
