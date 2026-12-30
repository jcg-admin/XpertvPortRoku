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
function EventPayload() as Dynamic
    return m.payload
end function
function RecordPlayerCall(method as String, title = "" as String, series = "" as String) as Dynamic
    if method = "CommitVodReturnProgress" then m.saved = [title,series]
    if method = "TakeVodCompletedEpisode"
        receipt = m.receipt
        m.receipt = invalid
        if receipt <> invalid then m.state = "loading"
        return receipt
    end if
    return invalid
end function
sub ClosePlayer()
    m.player.visible = false
    m.closes++
end sub
function IsLiveSection(section as String) as Boolean
    return false
end function
function VodNextEpisodeOfferEnabled() as Boolean
    return m.offerEnabled = true
end function
function FakeNextDialog() as Dynamic
    if m.failDialog then return invalid
    if m.promptSerial = invalid then m.promptSerial = 3
    m.promptSerial++
    return {serial:m.promptSerial,IsSameNode:NodeMatches,ObserveField:ObserveFakeDialog,UnobserveField:UnobserveFakeDialog,close:false}
end function
function ObserveFakeDialog(field as String, callback as String) as Boolean
    return true
end function
sub UnobserveFakeDialog(field as String)
end sub
function FakeNextScene() as Object
    return m.scene
end function
function EventField() as String
    return m.field
end function
sub NotifyNextChoice(dialog as Dynamic, selected as Dynamic, field as String)
    if dialog = invalid then return
    OnVodNextEpisodeChoice({owner:dialog,payload:selected,field:field,GetRoSGNode:EventOwner,GetData:EventPayload,GetField:EventField})
end sub
sub PrepareAutoFixture()
    m.fixtureScope = "account-a" : m.vodPlaybackScope = m.fixtureScope
    m.NAV = [{id:"series"}] : m.navIdx = 0
    m.switchingLive = false
    m.categories = [] : m.catIdx = -1
    m.vodDetailMode = "episode"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 1
    m.vodDetailSeasons = [{seasonId:"season",loaded:true,episodes:[{contentId:"a"},{contentId:"b"},{contentId:"c"}]}]
    m.vodDetailItem = m.vodDetailSeasons[0].episodes[1]
    m.vodDetailSeries = {contentId:"series"}
    m.vodEpisodeParentId = "season"
    m.lastVodPlaybackSeriesMode = true : m.lastVodPlaybackSeriesId = "season"
    m.lastVodPlaybackItem = m.vodDetailItem
    m.vodEpisodeNavigationEpoch = 7
    m.player = {serial:1,IsSameNode:NodeMatches,visible:true,state:"finished",vodContentId:"b",vodSeriesContentId:"season",CallFunc:RecordPlayerCall}
    m.player.episodeNavigation = BuildVodEpisodeNavigation("b","season",7)
    m.player.receipt = {epoch:7,contentId:"b",seriesId:"season",targetId:"c",direction:"next"}
    m.started = invalid : m.closes = 0
    m.offerEnabled = true : m.failDialog = false
    m.vodNextEpisodeChoice = invalid : m.vodDetailWarning = invalid
    m.top = {visible:true,GetScene:FakeNextScene,scene:{dialog:invalid}}
end sub
sub NotifyTerminal(state as String, owner as Object)
    OnPlayerState({owner:owner,payload:state,GetRoSGNode:EventOwner,GetData:EventPayload})
end sub
sub RetireVodDetailProbe()
end sub
sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String)
    m.started = {id:item.contentId,parent:seriesId,series:seriesMode}
end sub
sub Main()
    m.failures = 0
    PrepareAutoFixture()
    m.offerEnabled = false
    NotifyTerminal("finished",m.player)
    check_value("Default disabled closes without offering or starting", true, m.started = invalid and m.closes = 1 and m.vodDetailWarning = invalid)
    PrepareAutoFixture()
    NotifyTerminal("finished",m.player)
    check_value("Enabled offers cancel first without starting playback", true, m.started = invalid and m.closes = 0 and m.vodDetailWarning <> invalid and m.vodDetailWarning.buttons[0] = "Cancelar")
    dialog = m.vodDetailWarning
    NotifyTerminal("finished",m.player)
    check_value("Duplicate finish retains one owned prompt", true, m.started = invalid and m.closes = 0 and dialog <> invalid and dialog.IsSameNode(m.vodDetailWarning))
    NotifyNextChoice(dialog,1,"buttonSelected")
    check_value("Explicit next starts exactly admitted episode", true, m.started <> invalid and m.started.id = "c" and m.closes = 0 and m.player.saved = invalid)
    m.started = invalid
    NotifyNextChoice(dialog,1,"buttonSelected")
    check_value("Duplicate confirmation cannot start again", invalid, m.started)
    for each cause in ["cancel","back","account","title","disabled","protected","allocation"]
        PrepareAutoFixture()
        m.failDialog = cause = "allocation"
        NotifyTerminal("finished",m.player)
        dialog = m.vodDetailWarning
        if cause = "account" then m.fixtureScope = "account-b"
        if cause = "title" then m.player.vodContentId = "other"
        if cause = "disabled" then m.offerEnabled = false
        if cause = "protected" then m.vodDetailSeasons[0].episodes[2].isLock = true
        selection = 1 : field = "buttonSelected"
        if cause = "cancel" then selection = 0
        if cause = "back" then field = "wasClosed"
        NotifyNextChoice(dialog,selection,field)
        expectedCloses = 1
        if cause = "title" then expectedCloses = 0
        check_value("No playback on " + cause, true, m.started = invalid and m.vodDetailWarning = invalid and m.closes = expectedCloses)
    end for
    PrepareAutoFixture()
    NotifyTerminal("finished",m.player)
    retiredDialog = m.vodDetailWarning
    if retiredDialog <> invalid then RetireVodDetailWarning()
    PrepareAutoFixture()
    NotifyTerminal("finished",m.player)
    activeDialog = m.vodDetailWarning
    NotifyNextChoice(retiredDialog,1,"buttonSelected")
    check_value("Retired prompt cannot authorize a new prompt", true, m.started = invalid and activeDialog <> invalid and activeDialog.IsSameNode(m.vodDetailWarning))
    NotifyNextChoice(activeDialog,0,"buttonSelected")
    check_value("Cancel closes the active prompt exactly once", true, m.closes = 1 and m.vodDetailWarning = invalid and m.started = invalid)
    PrepareAutoFixture()
    m.player.receipt = invalid
    NotifyTerminal("finished",m.player)
    check_value("Unconfirmed finish closes instead of advancing", true, m.started = invalid and m.closes = 1)
    PrepareAutoFixture()
    m.fixtureScope = "account-b"
    NotifyTerminal("finished",m.player)
    check_value("Changed account cannot advance", true, m.started = invalid and m.closes = 1)
    PrepareAutoFixture()
    m.player.state = "stopped"
    NotifyTerminal("stopped",m.player)
    check_value("STOP never advances", true, m.started = invalid and m.closes = 1)
    PrepareAutoFixture()
    NotifyTerminal("finished",{serial:2,IsSameNode:NodeMatches})
    check_value("Retired renderer cannot advance or close", true, m.started = invalid and m.closes = 0)
    PrepareAutoFixture()
    m.player.episodeNavigation.nextId = ""
    NotifyTerminal("finished",m.player)
    check_value("Last episode closes instead of crossing season", true, m.started = invalid and m.closes = 1)
    PrepareAutoFixture()
    m.vodDetailSeasons[0].episodes[2].isLock = true
    NotifyTerminal("finished",m.player)
    check_value("Now protected next closes instead of advancing", true, m.started = invalid and m.closes = 1)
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
