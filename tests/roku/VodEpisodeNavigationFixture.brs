function CurrentWatchScope() as Dynamic
    return m.fixtureScope
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ValidEpisode(value as Dynamic) as Boolean
    return Type(value) = "String" and value <> ""
end function
function AllowedEpisode(item as Object) as Boolean
    return item.isLock <> true
end function
function IsCatAdult(item as Object) as Boolean
    return false
end function
function HasPlayableEpisodeId(value as Dynamic) as Boolean
    return ValidEpisode(value)
end function
function IsAvailableVodSeasonRow(item as Object) as Boolean
    return AllowedEpisode(item)
end function
function NodeMatches(other as Object) as Boolean
    return m.serial = other.serial
end function
function EventOwner() as Object
    return m.owner
end function
function EventPayload() as Object
    return m.payload
end function
sub RecordPlayerCall(method as String, title as String, series as String)
    if method = "CommitVodReturnProgress" then m.saved = [title,series]
end sub
sub RetireVodDetailProbe()
end sub
sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String)
    m.started = {id:item.contentId,parent:seriesId,series:seriesMode}
end sub
sub Main()
    m.failures = 0
    m.fixtureScope = "account-a"
    m.vodPlaybackScope = m.fixtureScope
    m.vodDetailMode = "episode"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 1
    m.vodDetailSeasons = [{seasonId:"season",loaded:true,episodes:[{contentId:"a"},{contentId:"b"},{contentId:"c"}]}]
    m.vodDetailItem = m.vodDetailSeasons[0].episodes[1]
    m.vodDetailSeries = {contentId:"series"}
    m.categories = [] : m.catIdx = -1
    m.vodEpisodeParentId = "season"
    m.lastVodPlaybackSeriesMode = true : m.lastVodPlaybackSeriesId = "season"
    m.lastVodPlaybackItem = m.vodDetailItem
    m.player = {serial:1,IsSameNode:NodeMatches,visible:true,state:"playing",vodContentId:"b",vodSeriesContentId:"season",CallFunc:RecordPlayerCall}
    navigation = BuildVodEpisodeNavigation("b","season",7)
    check_value("Both actual neighbors resolve with exact ownership", true, navigation.previousId = "a" and navigation.nextId = "c")
    m.vodEpisodeNavigationEpoch = 7
    m.player.episodeNavigation = navigation
    action = {epoch:7,contentId:"b",seriesId:"season",targetId:"c",direction:"next"}
    retired = {serial:2,IsSameNode:NodeMatches}
    OnVodEpisodeAction({owner:retired,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Retired player cannot navigate", true, m.started = invalid)
    action.epoch = 6
    OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Stale attempt cannot navigate", true, m.started = invalid)
    action.epoch = 7
    m.fixtureScope = "account-b"
    OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Other account cannot use old episode action with identical IDs", true, m.started = invalid)
    m.fixtureScope = invalid
    OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Logout cannot use old episode action", true, m.started = invalid)
    m.fixtureScope = "account-a"
    OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Manual next commits old progress and launches the exact episode", true, m.started.id = "c" and m.started.parent = "season" and m.player.saved[0] = "b" and m.player.saved[1] = "season" and m.vodDetailEpisodeIdx = 2 and m.vodDetailItem.contentId = "c")
    m.started = invalid
    OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Duplicate action is retired before new playback", true, m.started = invalid)
    m.player.vodContentId = "c" : m.lastVodPlaybackItem = m.vodDetailItem
    m.vodEpisodeNavigationEpoch = 8
    m.player.episodeNavigation = BuildVodEpisodeNavigation("c","season",8)
    previousAction = {epoch:8,contentId:"c",seriesId:"season",targetId:"b",direction:"previous"}
    OnVodEpisodeAction({owner:m.player,payload:previousAction,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Manual previous saves the current episode and starts its distinct predecessor", true, m.started.id = "b" and m.started.parent = "season" and m.player.saved[0] = "c" and m.vodDetailEpisodeIdx = 1)
    m.vodDetailSeasons[0].episodes[1].isLock = true
    result = ResolveVodEpisodeNeighbor(m.vodDetailSeasons[0], "c", "season", -1, ValidEpisode, AllowedEpisode)
    check_value("A protected neighboring chapter is never selected", invalid, result)
    m.vodDetailSeasons[0].episodes[1].isLock = false
    m.vodDetailSeasons[0].episodes.Push({contentId:"b"})
    result = ResolveVodEpisodeNeighbor(m.vodDetailSeasons[0], "c", "season", -1, ValidEpisode, AllowedEpisode)
    check_value("An ambiguous neighboring chapter is never selected", invalid, result)
    result = ResolveVodEpisodeNeighbor(m.vodDetailSeasons[0], "a", "season", -1, ValidEpisode, AllowedEpisode)
    check_value("Beginning of a season has no fake previous episode", invalid, result)
end sub
