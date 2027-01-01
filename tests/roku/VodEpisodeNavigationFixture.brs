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
    if method = "GetVodNextEpisodeNotice" then return m.nearEndPacket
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
function VodNextEpisodeMode() as String
    if not m.offerEnabled then return "off"
    return m.offerMode
end function
function FakeNextTimer() as Dynamic
    ' Doble conservado para reproducir el RED del temporizador retirado.
    if m.failTimer then return invalid
    if m.timerSerial = invalid then m.timerSerial = 20
    m.timerSerial++
    return {serial:m.timerSerial,IsSameNode:NodeMatches,ObserveField:ObserveFakeDialog,UnobserveField:UnobserveFakeDialog,control:"stop"}
end function
function FakeNextDialog() as Dynamic
    if m.failDialog then return invalid
    if m.promptSerial = invalid then m.promptSerial = 3
    m.promptSerial++
    return {serial:m.promptSerial,IsSameNode:NodeMatches,ObserveField:ObserveFakeDialog,UnobserveField:UnobserveFakeDialog,close:false,wasClosed:false}
end function
function ObserveFakeDialog(field as String, callback as String) as Boolean
    return true
end function
sub UnobserveFakeDialog(field as String)
end sub
function ObserveSeasonTask(field as String, callback as String) as Boolean
    if field = "rawResp" and m.changeContext then m.config.kv = "B"
    return true
end function
function Api_OpTask(op as String, args as Object) as Dynamic
    if m.failSeasonTask then return invalid
    if m.taskSerial = invalid then m.taskSerial = 50
    m.taskSerial++
    m.lastTask = {serial:m.taskSerial,IsSameNode:NodeMatches,ObserveField:ObserveSeasonTask,UnobserveField:UnobserveFakeDialog,control:"STOP",request:args,config:m.fixtureProviderConfig,changeContext:m.changeContextOnSeasonObserve}
    return m.lastTask
end function
function Api_ParseOp(value as Dynamic) as Dynamic
    m.seasonParses++
    if m.replaceSeasonOnSignal = true then return ParseSeasonSignal(value)
    return value
end function
function FirstImageUrl(item as Object) as String
    return ""
end function
sub NotifySeasonResult(task as Dynamic, payload as Dynamic)
    if task = invalid then return
    OnVodEpisodeSeasonResponse({owner:task,payload:payload,GetRoSGNode:EventOwner,GetData:EventPayload})
end sub
sub PrepareUnloadedSeason(automatic as Boolean, previous = false as Boolean)
    PrepareAutoFixture()
    m.vodDetailSeasons = [{seasonId:"season",key:"1",loaded:true,episodes:[{contentId:"b"}]},{seasonId:"next-season",key:"2",loaded:false,episodes:[]}]
    if previous
        m.vodDetailSeasons = [{seasonId:"next-season",key:"1",loaded:false,episodes:[]},{seasonId:"season",key:"2",loaded:true,episodes:[{contentId:"b"}]}]
        m.vodDetailSeasonIdx = 1
    end if
    m.vodDetailItem = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes[0] : m.lastVodPlaybackItem = m.vodDetailItem
    m.vodDetailEpisodeIdx = 0
    m.player.episodeNavigation = BuildVodEpisodeNavigation("b","season",7)
    action = {epoch:7,contentId:"b",seriesId:"season",targetId:"",targetSeriesId:"next-season",pending:true,direction:"next"}
    if previous then action.direction = "previous"
    if automatic
        m.player.receipt = action
        NotifyTerminal("finished",m.player)
    else
        m.player.state = "playing"
        OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    end if
end sub
function FakeNextScene() as Object
    return m.scene
end function
function EventField() as String
    return m.field
end function
function v4a21() as Dynamic
    return m.fixtureProviderConfig
end function
function v4a21_activeKv() as String
    if m.fixtureProviderConfig=invalid then return ""
    return m.fixtureProviderConfig.kv
end function
function v4a25() as Dynamic
    return m.fixtureProviderSession
end function
sub PrepareAutoFixture()
    m.changeContextOnSeasonObserve=false
    m.replaceSeasonOnSignal=false
    m.fixtureProviderConfig={kv:"A"}
    m.fixtureProviderSession={portalCode:"provider",token:"A-token"}
    m.seasonParses=0
    m.vodResumeSeasonRequest=invalid : m.vodResumeSeasonSnapshot=invalid
    m.vodNearEndCancelled=invalid
    m.vodNearEndPanel=invalid
    m.vodNearEndScene=invalid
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
    m.offerEnabled = true : m.offerMode = "auto" : m.failDialog = false : m.failTimer = false
    m.vodNextEpisodeTimer = invalid
    m.vodEpisodeSeasonRequest = invalid : m.lastTask = invalid : m.failSeasonTask = false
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
    group = EpisodeFixtureGroup()
    if group = "all" or group = "season" then CheckSeasonTransfers()
    if group = "season" and CheckSeasonDecodeOwner() then CheckReplacedSeasonDuringDecode()
    if group = "all" or group = "player" then CheckPlayerNavigation()
    if group = "all" or group = "resume" then CheckResumeJourneys()
    if group = "all" or group = "boundary"
        if IncludeResumeBoundary() then CheckResumeSeasonBoundary()
    end if
end sub

sub CheckSeasonTransfers()
    PrepareAutoFixture()
    m.vodDetailSeasons = [{seasonId:"season",key:"1",loaded:true,episodes:[{contentId:"b"}]}, {seasonId:"next-season",key:"2",loaded:true,episodes:[{contentId:"b"},{contentId:"d"}]}]
    m.vodDetailItem = m.vodDetailSeasons[0].episodes[0] : m.lastVodPlaybackItem = m.vodDetailItem
    m.vodDetailEpisodeIdx = 0 : m.player.state = "playing"
    navigation = BuildVodEpisodeNavigation("b","season",7)
    m.player.episodeNavigation = navigation
    check_value("Boundary action binds equal child ID to a different season", true, navigation.nextId = "b" and navigation.nextSeriesId = "next-season")
    cross = {epoch:7,contentId:"b",seriesId:"season",targetId:"b",targetSeriesId:"wrong-season",direction:"next"}
    OnVodEpisodeAction({owner:m.player,payload:cross,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Wrong target season never starts", invalid,m.started)
    cross.targetSeriesId = "next-season"
    OnVodEpisodeAction({owner:m.player,payload:cross,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Next season starts exact child and parent after preserving progress", true, m.started <> invalid and m.started.id = "b" and m.started.parent = "next-season" and m.player.saved[1] = "season" and m.vodDetailSeasonIdx = 1 and m.vodEpisodeParentId = "next-season")
    m.started = invalid
    m.player.vodSeriesContentId = "next-season" : m.lastVodPlaybackSeriesId = "next-season"
    m.lastVodPlaybackItem = m.vodDetailItem
    m.vodEpisodeNavigationEpoch = 8
    m.player.episodeNavigation = BuildVodEpisodeNavigation("b","next-season",8)
    prior = {epoch:8,contentId:"b",seriesId:"next-season",targetId:"b",targetSeriesId:"season",direction:"previous"}
    OnVodEpisodeAction({owner:m.player,payload:prior,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Previous season selects its last chapter without confusing IDs", true, m.started <> invalid and m.started.parent = "season" and m.vodDetailSeasonIdx = 0)
    PrepareAutoFixture()
    m.vodDetailSeasons = [{seasonId:"season",key:"1",loaded:true,episodes:[{contentId:"b"}]},{seasonId:"next-season",key:"2",loaded:true,episodes:[{contentId:"c"}]}]
    m.vodDetailItem = m.vodDetailSeasons[0].episodes[0] : m.lastVodPlaybackItem = m.vodDetailItem
    m.vodDetailEpisodeIdx = 0
    m.player.episodeNavigation = BuildVodEpisodeNavigation("b","season",7)
    m.player.receipt = {epoch:7,contentId:"b",seriesId:"season",targetId:"c",targetSeriesId:"next-season",direction:"next"}
    NotifyTerminal("finished",m.player)
    check_value("Confirmed completion crosses only an admitted season boundary", true, m.started <> invalid and m.started.id = "c" and m.started.parent = "next-season" and m.vodDetailSeasonIdx = 1)
    for each cause in ["protected","duplicate","gap","unknown","unloaded"]
        PrepareAutoFixture()
        m.vodDetailSeasons = [{seasonId:"season",key:"1",loaded:true,episodes:[{contentId:"b"}]},{seasonId:"next-season",key:"2",loaded:true,episodes:[{contentId:"c"}]}]
        m.vodDetailItem = m.vodDetailSeasons[0].episodes[0] : m.lastVodPlaybackItem = m.vodDetailItem
        m.vodDetailEpisodeIdx = 0
        following = m.vodDetailSeasons[1]
        if cause = "protected" then following.episodes[0].isLock = true
        if cause = "duplicate" then following.episodes.Push({contentId:"c"})
        if cause = "gap" then following.key = "3"
        if cause = "unknown" then following.key = ""
        if cause = "unloaded" then following.loaded = false
        navigation = BuildVodEpisodeNavigation("b","season",7)
        check_value("No invented cross-season child for " + cause, "", navigation.nextId)
    end for
    PrepareUnloadedSeason(false)
    task = m.lastTask
    check_value("Unloaded adjacent season issues exact itemData request only", true, task <> invalid and task.request.contentId = "next-season" and task.request.itemType = "0" and task.control = "RUN" and m.started = invalid)
    NotifySeasonResult(task,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"c",episodeNumber:"2"},{contentId:"a",episodeNumber:"1"}]}})
    check_value("Owned season result starts first admitted ordered chapter", true, m.started <> invalid and m.started.id = "a" and m.started.parent = "next-season" and m.player.saved[1] = "season" and m.vodEpisodeSeasonRequest = invalid and task.control = "STOP")
    m.started = invalid
    NotifySeasonResult(task,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"d"}]}})
    check_value("Duplicate result cannot launch playback", invalid,m.started)
    PrepareUnloadedSeason(true)
    task = m.lastTask
    NotifySeasonResult(task,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"c"}]}})
    check_value("Confirmed completed episode loads before starting successor", true, m.started <> invalid and m.started.id = "c" and m.started.parent = "next-season" and m.player.saved = invalid)
    for each cause in ["account","title","wrong-parent","cancel","protected","stopped","duplicate"]
        PrepareUnloadedSeason(false)
        task = m.lastTask
        data = {assetData:{contentId:"next-season",simpleProgramList:[{contentId:"c"}]}}
        if cause = "account" then m.fixtureScope = "account-b"
        if cause = "title" then m.player.vodContentId = "other"
        if cause = "wrong-parent" then data.assetData.contentId = "other-season"
        if cause = "protected" then data.assetData.simpleProgramList[0].isLock = true
        if cause = "stopped" then m.player.state = "stopped"
        if cause = "duplicate" then data.assetData.simpleProgramList.Push({contentId:"c"})
        if cause = "cancel" and m.vodEpisodeSeasonRequest <> invalid
            NotifySeasonCancel(m.vodEpisodeSeasonRequest.dialog,0,"buttonSelected")
        end if
        NotifySeasonResult(task,data)
        check_value("Unloaded season rejects " + cause, true, m.started = invalid and m.vodEpisodeSeasonRequest = invalid)
    end for
    for each cause in ["child-season","child-parent","detail-season","locked-edge","malformed-edge","duplicate-number","duplicate-raw-id","unknown-restricted-edge"]
        PrepareUnloadedSeason(false)
        rows = [{contentId:"first",episodeNumber:1},{contentId:"second",episodeNumber:2}]
        detail = {contentId:"next-season",simpleProgramList:rows}
        if cause = "child-season" then rows[0].seasonNumber = 3
        if cause = "child-parent" then rows[0].seriesContentId = "other"
        if cause = "detail-season" then detail.seasonNumber = 3
        if cause = "locked-edge" then rows[0].isLock = true
        if cause = "malformed-edge" then rows[0].contentId = invalid
        if cause = "duplicate-number" then rows[1].episodeNumber = 1
        if cause = "duplicate-raw-id"
            rows[1].contentId = "first"
            rows[1].isLock = true
        end if
        if cause = "unknown-restricted-edge"
            rows[0].episodeNumber = invalid
            rows[0].isLock = true
        end if
        NotifySeasonResult(m.lastTask,{assetData:detail})
        check_value("Raw boundary refuses " + cause, true, m.started = invalid and m.vodDetailSeasons[1].loaded = false)
    end for
    PrepareUnloadedSeason(false)
    NotifySeasonResult(m.lastTask,{assetData:{contentId:"next-season",seasonNumber:"02",simpleProgramList:[{contentId:"first",episodeNumber:1,seasonNumber:2,seriesContentId:"next-season"},{contentId:"locked",episodeNumber:2,isLock:true},{contentId:"third",episodeNumber:3}]}})
    check_value("Valid ordered edge allows restricted interior to remain excluded", true, m.started <> invalid and m.started.id = "first" and m.vodDetailSeasons[1].episodes.Count() = 2)
    PrepareUnloadedSeason(false,true)
    NotifySeasonResult(m.lastTask,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"first",episodeNumber:1},{contentId:"locked",episodeNumber:2,isLock:true}]}})
    check_value("Previous season cannot skip its restricted last raw chapter", true, m.started = invalid and m.vodDetailSeasons[0].loaded = false)
    PrepareUnloadedSeason(false,true)
    NotifySeasonResult(m.lastTask,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"first",episodeNumber:1},{contentId:"last",episodeNumber:2}]}})
    check_value("Previous season uses known last chapter without invented metadata", true, m.started <> invalid and m.started.id = "last" and m.started.parent = "next-season")
    PrepareUnloadedSeason(false)
    retiredTask = m.lastTask
    if m.vodEpisodeSeasonRequest <> invalid then RetireVodEpisodeSeasonRequest()
    PrepareUnloadedSeason(false)
    activeTask = m.lastTask
    NotifySeasonResult(retiredTask,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"obsolete"}]}})
    check_value("Retired season task cannot consume a different request", true, m.started = invalid and activeTask <> invalid and activeTask.IsSameNode(m.vodEpisodeSeasonRequest.task))
    NotifySeasonResult(activeTask,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"current"}]}})
    check_value("New owned task starts current chapter", true, m.started <> invalid and m.started.id = "current")
    PrepareUnloadedSeason(true)
    m.offerMode = "off"
    m.offerEnabled = false
    NotifySeasonResult(m.lastTask,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"c"}]}})
    check_value("Preference change while loading cannot start automatically", true, m.started = invalid and m.vodEpisodeSeasonRequest = invalid and m.closes = 1)
end sub

sub CheckPlayerNavigation()
    PrepareAutoFixture()
    NotifyTerminal("finished",m.player)
    check_value("Verified natural completion immediately starts next without prompt or timer", true, m.started <> invalid and m.started.id = "c" and m.started.parent = "season" and m.vodDetailWarning = invalid and m.vodNextEpisodeTimer = invalid and m.closes = 0)
    check_value("Automatic advance does not repeat old progress commit", true, m.player.saved = invalid)
    m.started = invalid
    NotifyTerminal("finished",m.player)
    check_value("Duplicate completion cannot advance again", invalid, m.started)
    for each cause in ["cancelled","account","title","epoch","protected","hidden","foreign-modal","warning","disabled","invalid-receipt","wrong-target"]
        PrepareAutoFixture()
        if cause = "cancelled" then m.vodNearEndCancelled = {scope:m.vodPlaybackScope,epoch:7,contentId:"b",seriesId:"season"}
        if cause = "account" then m.fixtureScope = "account-b"
        if cause = "title" then m.player.vodContentId = "other"
        if cause = "epoch" then m.vodEpisodeNavigationEpoch = 8
        if cause = "protected" then m.vodDetailSeasons[0].episodes[2].isLock = true
        if cause = "hidden" then m.top.visible = false
        if cause = "foreign-modal" then m.top.scene.dialog = FakeNextDialog()
        if cause = "warning" then m.vodDetailWarning = FakeNextDialog()
        if cause = "disabled" then m.offerEnabled = false
        if cause = "invalid-receipt" then m.player.receipt = invalid
        if cause = "wrong-target" then m.player.receipt.targetId = "other"
        NotifyTerminal("finished",m.player)
        check_value("Natural completion rejects " + cause, true, m.started = invalid)
    end for
    PrepareAutoFixture()
    m.offerEnabled = false
    NotifyTerminal("finished",m.player)
    check_value("Explicit off closes without offering or starting", true, m.started = invalid and m.closes = 1 and m.vodDetailWarning = invalid)
    PrepareAutoFixture()
    m.failDialog = true
    m.failTimer = true
    NotifyTerminal("finished",m.player)
    check_value("Same season automatic advance needs no dialog or timer allocation", true, m.started <> invalid and m.started.id = "c" and m.vodDetailWarning = invalid and m.vodNextEpisodeTimer = invalid)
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
    if CheckNearEndCancel() then
        PrepareAutoFixture()
        m.offerMode="auto"
        m.vodNearEndCancelled={scope:m.vodPlaybackScope,epoch:7,contentId:"b",seriesId:"season"}
        NotifyTerminal("finished",m.player)
        check_value("Explicit near-end cancel suppresses exact terminal automatic offer",true,m.vodNextEpisodeTimer=invalid and m.vodDetailWarning=invalid and m.closes=1)
    end if
    if CheckNearEndHome() then CheckHomeNoticeActions()
end sub

sub CheckResumeJourneys()
    if IncludeEpisodeModalCases() then CheckEpisodeModalCases()
    if IncludeProviderSeasonCases() then CheckProviderSeasonCases()
    if IncludeResumeSeasonCases() then CheckResumeSeasonLegacy()
    if IncludeResumeSeasonHydration() then CheckResumeSeasonHydration()
end sub

sub PrepareNearEndHome()
    PrepareAutoFixture()
    m.player.state="playing"
    m.player.displayMode="fullscreen"
    m.player.menuOpen=false
    m.player.nearEndPacket={epoch:7,contentId:"b",seriesId:"season",targetId:"c",targetSeriesId:"season",direction:"next",pending:false,remainingSeconds:9,generation:4,attempt:5}
    m.top.scene.serial=88
    m.top.scene.IsSameNode=NodeMatches
    m.top.scene.ObserveField=ObserveFakeDialog
    m.top.scene.UnobserveField=UnobserveFakeDialog
    m.vodNearEndObserver=true
    m.vodNearEndPanel={visible:false}
    m.vodNearEndTitle={text:""}
    m.vodNearEndCountdown={text:""}
    m.vodNearEndPlay={color:""}
    m.vodNearEndCancel={color:""}
    m.vodNearEndHint={text:""}
    m.vodNearEndOwner=invalid
    m.vodNearEndFocus=-1
end sub
sub NotifyNearEnd(owner as Object)
    OnVodNearEndNotice({owner:owner,GetRoSGNode:EventOwner})
end sub
sub CheckHomeNoticeActions()
    PrepareNearEndHome()
    NotifyNearEnd(m.player)
    check_value("Current notice displays without taking remote control focus",true,m.vodNearEndPanel.visible and m.vodNearEndFocus=-1 and m.vodNearEndCountdown.text="Quedan 9 s")
    check_value("Horizontal seek remains available before opting into notice",false,HandleVodNearEndKey("left"))
    NotifyNearEnd(m.player)
    HandleVodNearEndKey("up")
    check_value("Up explicitly selects the notice action",0,m.vodNearEndFocus)
    HandleVodNearEndKey("OK")
    check_value("Play now navigates only to admitted child and saves old progress",true,m.started.id="c" and m.player.saved[0]="b" and not m.vodNearEndPanel.visible)
    PrepareNearEndHome()
    NotifyNearEnd(m.player)
    HandleVodNearEndKey("up")
    HandleVodNearEndKey("right")
    HandleVodNearEndKey("OK")
    check_value("Cancel hides notice and does not start playback",true,m.started=invalid and not m.vodNearEndPanel.visible and m.vodNearEndCancelled.epoch=7)
    NotifyNearEnd(m.player)
    check_value("Canceled notice cannot reopen for the same episode",false,m.vodNearEndPanel.visible)
    m.player.state="finished"
    m.offerMode="auto"
    NotifyTerminal("finished",m.player)
    check_value("Actual UI cancel suppresses terminal automatic offer",true,m.vodNextEpisodeTimer=invalid and m.closes=1 and m.started=invalid)
    PrepareNearEndHome()
    NotifyNearEnd(m.player)
    HandleVodNearEndKey("up")
    m.vodDetailSeasons[0].episodes[2].isLock=true
    HandleVodNearEndKey("OK")
    check_value("Newly restricted next destination cannot start",true,m.started=invalid and not m.vodNearEndPanel.visible)
    PrepareNearEndHome()
    NotifyNearEnd({serial:2,IsSameNode:NodeMatches})
    check_value("Retired player cannot show current Home notice",false,m.vodNearEndPanel.visible)
    NotifyNearEnd(m.player)
    HandleVodNearEndKey("up")
    m.fixtureScope="changed"
    HandleVodNearEndKey("OK")
    check_value("Scope change revokes selected action",true,m.started=invalid and not m.vodNearEndPanel.visible)
    PrepareNearEndHome()
    NotifyNearEnd(m.player)
    m.player.menuOpen=true
    NotifyNearEnd(m.player)
    check_value("Open player menu retires notice",false,m.vodNearEndPanel.visible)
    PrepareNearEndHome()
    NotifyNearEnd(m.player)
    m.top.scene.dialog={}
    OnHomeNearEndDialogChanged({owner:m.top.scene,GetRoSGNode:EventOwner})
    check_value("Scene modal retires notice",false,m.vodNearEndPanel.visible)
end sub

sub NotifySeasonCancel(dialog as Object,value as Dynamic,field as String)
    OnVodEpisodeSeasonCancel({owner:dialog,payload:value,field:field,GetRoSGNode:EventOwner,GetData:EventPayload,GetField:EventField})
end sub

sub CheckEpisodeModalCases()
    PrepareAutoFixture()
    modal = FakeNextDialog()
    m.top.scene.dialog = modal
    NotifyTerminal("finished",m.player)
    check_value("Foreign modal prevents automatic dispatch", true, m.started = invalid and m.top.scene.dialog.IsSameNode(modal))
    PrepareAutoFixture()
    NotifyTerminal("finished",m.player)
    check_value("Owned natural completion needs no modal receiver", true, m.started <> invalid and m.vodDetailWarning = invalid and m.top.scene.dialog = invalid)
    PrepareUnloadedSeason(false)
    dialog = m.vodEpisodeSeasonRequest.dialog
    task = m.lastTask
    NotifySeasonCancel(dialog,false,"wasClosed")
    check_value("Nonterminal season dialog notification cannot cancel the owned transfer",true,m.vodEpisodeSeasonRequest <> invalid and task.control = "RUN")
    NotifySeasonResult(task,{assetData:{contentId:"next-season",simpleProgramList:[{contentId:"valid"}]}})
    check_value("Owned unloaded-season response still starts exact child after false close",true,m.started <> invalid and m.started.id = "valid" and m.started.parent = "next-season")
end sub

sub CheckProviderSeasonCases()
    payload={assetData:{contentId:"next-season",simpleProgramList:[{contentId:"next-chapter"}]}}
    PrepareUnloadedSeason(false)
    task=m.lastTask
    m.fixtureProviderSession.token="renewed"
    NotifySeasonResult(task,payload)
    check_value("Token renewal admits original owned season",true,m.started<>invalid and m.started.id="next-chapter" and m.seasonParses=1)
    for each auto in [false,true]
        PrepareUnloadedSeason(auto)
        task=m.lastTask
        dialog=m.vodEpisodeSeasonRequest.dialog
        m.fixtureProviderConfig.kv="B"
        NotifySeasonResult(task,payload)
        check_value("Retired provider response never parses or starts; auto="+SafeStr(auto),true,m.started=invalid and m.seasonParses=0 and m.vodEpisodeSeasonRequest=invalid and task.control="STOP" and dialog.close and m.closes=0)
    end for
    PrepareUnloadedSeason(true)
    task=m.lastTask
    m.fixtureProviderConfig.kv="B"
    OnVodEpisodeSeasonError({owner:task,payload:invalid,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Retired provider error must not close current player",true,m.started=invalid and m.closes=0 and task.control="STOP" and m.vodEpisodeSeasonRequest=invalid)
    PrepareUnloadedSeason(true)
    task=m.lastTask
    dialog=m.vodEpisodeSeasonRequest.dialog
    m.fixtureProviderConfig.kv="B"
    NotifySeasonCancel(dialog,0,"buttonSelected")
    check_value("Retired provider cancel does not close current player",true,m.closes=0 and task.control="STOP" and m.vodEpisodeSeasonRequest=invalid)
    PrepareUnloadedSeason(false)
    RetireVodEpisodeSeasonRequest()
    m.top.scene.dialog=invalid
    m.changeContextOnSeasonObserve=true
    request={epoch:7,contentId:"b",seriesId:"season",targetId:"",targetSeriesId:"next-season",pending:true,direction:"next"}
    OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Provider replaced during observer setup must not dispatch next season",true,m.lastTask.control="STOP" and m.vodEpisodeSeasonRequest=invalid and m.top.scene.dialog=invalid and m.started=invalid)
    PrepareUnloadedSeason(false)
    RetireVodEpisodeSeasonRequest()
    m.top.scene.dialog=invalid
    m.lastTask=invalid
    m.fixtureProviderConfig=invalid
    request={epoch:7,contentId:"b",seriesId:"season",targetId:"",targetSeriesId:"next-season",pending:true,direction:"next"}
    OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Unavailable provider cannot start a season transfer",true,m.lastTask=invalid and m.vodEpisodeSeasonRequest=invalid)
end sub

function ResumeFixtureOwnerCall(method as String) as Dynamic
    if method = "StartDetailRequest"
        m.startedRequest = true
        return true
    end if
    return invalid
end function

function CreateVodDetailRequestOwner(contentId as String,itemType as String,requestKey as Dynamic,scope as Dynamic,catalogContext as Dynamic) as Dynamic
    if m.taskSerial = invalid then m.taskSerial = 80
    m.taskSerial++
    owner = {serial:m.taskSerial,IsSameNode:NodeMatches,ObserveField:ObserveFakeDialog,UnobserveField:UnobserveFakeDialog,CallFunc:ResumeFixtureOwnerCall,contentId:contentId,itemType:itemType}
    m.resumeOwner=owner
    return owner
end function

sub ReleaseVodDetailRequestOwner(owner as Object)
    owner.retired=true
end sub

function VodCatalogRowContextAllowed(row as Dynamic) as Boolean
    if Type(row) <> "roAssociativeArray" then return false
    if row._historyScope <> invalid and row._historyScope <> CurrentWatchScope() then return false
    if row._homeContinueScope <> invalid and row._homeContinueScope <> CurrentWatchScope() then return false
    if row.isLock <> invalid and Type(row.isLock) <> "Boolean" then return false
    return true
end function

function EpisodeSeasonKey(row as Object) as String
    return SafeStr(row.seasonNumber)
end function

sub PrepareResumeSeasonFixture()
    PrepareAutoFixture()
    m.vodResumeSeasonRequest=invalid : m.vodResumeSeasonSnapshot=invalid : m.resumeOwner=invalid
    m.vodDetailMode="movie"
    m.vodDetailSeries=invalid : m.vodDetailSeasons=[] : m.vodEpisodeParentId=""
    m.vodDetailItem={contentId:"b",_historySeriesMode:true,_historySeriesContentId:"season",_historyScope:m.fixtureScope}
    m.lastVodPlaybackItem=m.vodDetailItem
    m.player.state="playing"
    m.player.episodeNavigation={}
    m.player.position=42
end sub

function ResumeSeasonPayload() as Object
    return {assetData:{contentId:"season",seasonNumber:"1",simpleProgramList:[{contentId:"c",seriesContentId:"season",episodeNumber:"3"},{contentId:"a",seriesContentId:"season",episodeNumber:"1"},{contentId:"b",seriesContentId:"season",episodeNumber:"2"}]}}
end function

sub CheckResumeSeasonLegacy()
    PrepareResumeSeasonFixture()
    payload=ResumeSeasonPayload()
    rows=payload.assetData.simpleProgramList
    OrderVisibleVodEpisodes(rows)
    m.vodResumeSeasonSnapshot={child:"b",parent:"season",epoch:7,scope:m.fixtureScope,catalogContext:CurrentPortalCatalogContext(),detail:payload.assetData,season:{seasonId:"season",key:"1",loaded:true,episodes:rows},index:1}
    navigation=BuildVodEpisodeNavigation("b","season",7)
    check_value("Resume context exposes the admitted same-season successor",true,navigation.nextId="c" and navigation.nextSeriesId="season" and navigation.previousId="a")
end sub

sub CheckResumeSeasonHydration()
    PrepareResumeSeasonFixture()
    StartVodResumeSeason(m.vodDetailItem,"season")
    owner=m.resumeOwner
    check_value("Resume requests only its verified parent as itemData type zero",true,owner<>invalid and owner.contentId="season" and owner.itemType="0" and owner.startedRequest=true and m.player.episodeNavigation.resumeState="loading")
    OnVodResumeSeasonResponse({owner:owner,payload:ResumeSeasonPayload(),GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Response retires owner and exposes next without starting or seeking",true,owner.retired=true and m.vodResumeSeasonRequest=invalid and m.player.episodeNavigation.nextId="c" and m.player.position=42 and m.started=invalid and m.vodDetailMode="movie")
    action={epoch:7,contentId:"b",seriesId:"season",targetId:"c",targetSeriesId:"season",direction:"next"}
    m.player.state="finished"
    m.player.receipt=action
    NotifyTerminal("finished",m.player)
    check_value("Hydrated history advances only after its owned completion receipt",true,m.started<>invalid and m.started.id="c" and m.player.saved=invalid)
    PrepareResumeSeasonFixture()
    StartVodResumeSeason(m.vodDetailItem,"season")
    OnVodResumeSeasonResponse({owner:m.resumeOwner,payload:ResumeSeasonPayload(),GetRoSGNode:EventOwner,GetData:EventPayload})
    m.player.state="playing"
    OnVodEpisodeAction({owner:m.player,payload:action,GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Explicit next commits current progress and starts exact admitted child",true,m.started<>invalid and m.started.id="c" and m.started.parent="season" and m.player.saved[0]="b" and m.vodDetailMode="episode")
    for each cause in ["foreign-parent","missing-child","duplicate-child","foreign-row-parent","foreign-row-scope","foreign-season","malformed-season","malformed-parent-season","mixed-order","duplicate-order","locked-current","locked-next","provider-changed","scope-changed","epoch-changed","cancelled"]
        PrepareResumeSeasonFixture()
        StartVodResumeSeason(m.vodDetailItem,"season")
        owner=m.resumeOwner
        data=ResumeSeasonPayload()
        rows=data.assetData.simpleProgramList
        if cause="foreign-parent" then data.assetData.contentId="foreign"
        if cause="missing-child" then rows.Delete(2)
        if cause="duplicate-child" then rows.Push(rows[2])
        if cause="foreign-row-parent" then rows[0].seriesContentId="foreign"
        if cause="foreign-row-scope" then rows[0]._historyScope="foreign"
        if cause="foreign-season" then rows[0].seasonNumber="2"
        if cause="malformed-season" then rows[0].seasonNumber={}
        if cause="malformed-parent-season" then data.assetData.seasonNumber={}
        if cause="mixed-order" then rows[0].Delete("episodeNumber")
        if cause="duplicate-order" then rows[0].episodeNumber="2"
        if cause="locked-current" then rows[2].isLock=true
        if cause="locked-next" then rows[0].isLock=true
        if cause="provider-changed" then m.fixtureProviderConfig.kv="B"
        if cause="scope-changed" then m.fixtureScope="other"
        if cause="epoch-changed" then m.vodEpisodeNavigationEpoch=8
        if cause="cancelled" then RetireVodResumeSeason()
        OnVodResumeSeasonResponse({owner:owner,payload:data,GetRoSGNode:EventOwner,GetData:EventPayload})
        noNext=m.player.episodeNavigation.nextId=invalid or m.player.episodeNavigation.nextId=""
        check_value("Unsafe resume response never supplies a next action: "+cause,true,noNext and m.started=invalid and owner.retired=true and m.player.position=42)
    end for
    for each cause in ["provider","scope","epoch"]
        for each terminal in ["response","error"]
            PrepareResumeSeasonFixture()
            StartVodResumeSeason(m.vodDetailItem,"season")
            owner=m.resumeOwner
            if cause="provider" then m.fixtureProviderConfig.kv="B"
            if cause="scope" then m.fixtureScope="other"
            if cause="epoch" then m.vodEpisodeNavigationEpoch=8
            event={owner:owner,payload:ResumeSeasonPayload(),GetRoSGNode:EventOwner,GetData:EventPayload}
            if terminal="response"
                OnVodResumeSeasonResponse(event)
            else
                OnVodResumeSeasonError(event)
            end if
            check_value("Stale "+cause+" "+terminal+" retires matching loading status",true,m.vodResumeSeasonRequest=invalid and owner.retired and m.player.episodeNavigation.resumeState<>"loading" and m.player.position=42)
        end for
    end for
    for each terminal in ["response","error"]
        PrepareResumeSeasonFixture()
        StartVodResumeSeason(m.vodDetailItem,"season")
        owner=m.resumeOwner
        m.vodEpisodeNavigationEpoch=8
        m.player.episodeNavigation={contentId:"b",seriesId:"season",epoch:8,resumeSerial:999,resumeState:"loading"}
        event={owner:owner,payload:ResumeSeasonPayload(),GetRoSGNode:EventOwner,GetData:EventPayload}
        if terminal="response"
            OnVodResumeSeasonResponse(event)
        else
            OnVodResumeSeasonError(event)
        end if
        check_value("Stale "+terminal+" cannot clear successor loading",true,m.player.episodeNavigation.resumeSerial=999 and m.player.episodeNavigation.resumeState="loading" and owner.retired)
    end for
    PrepareResumeSeasonFixture()
    m.vodDetailItem._historyScope=invalid
    StartVodResumeSeason(m.vodDetailItem,"season")
    check_value("Unowned history cannot dispatch parent request",true,m.resumeOwner=invalid and m.player.position=42)
    PrepareResumeSeasonFixture()
    StartVodResumeSeason(m.vodDetailItem,"season")
    retired=m.resumeOwner
    RetireVodResumeSeason()
    StartVodResumeSeason(m.vodDetailItem,"season")
    owned=m.resumeOwner
    OnVodResumeSeasonResponse({owner:retired,payload:ResumeSeasonPayload(),GetRoSGNode:EventOwner,GetData:EventPayload})
    check_value("Late retired response cannot consume replacement",true,m.vodResumeSeasonRequest.owner.IsSameNode(owned) and m.player.episodeNavigation.resumeState="loading")
    OnVodResumeSeasonError({owner:owned,GetRoSGNode:EventOwner})
    check_value("Current error retires only its request; playback remains",true,owned.retired and m.vodResumeSeasonRequest=invalid and m.player.visible and m.player.position=42 and m.player.episodeNavigation.resumeState="unavailable")
end sub

function PrepareResumeSeasonBoundary(cause = "" as String) as Object
    PrepareResumeSeasonFixture()
    StartVodResumeSeason(m.vodDetailItem,"season")
    data = ResumeSeasonPayload()
    data.assetData.simpleProgramList.Delete(0)
    directory=[{contentId:"season",seasonNumber:"1"},{contentId:"season-two",seasonNumber:"2"}]
    if cause="missing-origin" then directory.Delete(0)
    if cause="duplicate-id" then directory.Push({contentId:"season-two",seasonNumber:"2"})
    if cause="duplicate-number" then directory.Push({contentId:"foreign",seasonNumber:"2"})
    if cause="gap" then directory[1].seasonNumber="3"
    if cause="foreign-origin" then directory[0].contentId="foreign"
    if cause="locked" then directory[1].isLock=true
    if cause="malformed" then directory[1].seasonNumber={}
    if cause="foreign-scope" then directory[1]._historyScope="other"
    data.assetData.sameSeasonSeriesList=directory
    if cause="no-directory" then data.assetData.Delete("sameSeasonSeriesList")
    OnVodResumeSeasonResponse({owner:m.resumeOwner,payload:data,GetRoSGNode:EventOwner,GetData:EventPayload})
    return {epoch:7,contentId:"b",seriesId:"season",targetId:"",targetSeriesId:"season-two",pending:true,direction:"next"}
end function

sub CheckResumeSeasonBoundary()
    for each cause in ["success","cancel","scope","off"]
        request=PrepareResumeSeasonBoundary()
        m.player.state="finished"
        m.player.receipt=request
        NotifyTerminal("finished",m.player)
        task=m.lastTask
        owner=m.vodEpisodeSeasonRequest
        if cause="cancel" and owner<>invalid then NotifySeasonCancel(owner.dialog,0,"buttonSelected")
        if cause="scope" then m.fixtureScope="changed"
        if cause="off" then m.offerEnabled=false
        NotifySeasonResult(task,{assetData:{contentId:"season-two",seasonNumber:"2",simpleProgramList:[{contentId:"d",seasonNumber:"2",episodeNumber:1,seriesContentId:"season-two"}]}})
        if cause="success"
            check_value("Resumed history naturally crosses owned season without authorization",true,m.started<>invalid and m.started.id="d" and m.started.parent="season-two" and m.player.saved=invalid and m.vodDetailWarning=invalid)
        else
            check_value("Automatic resumed boundary cannot advance after "+cause,true,task<>invalid and task.control="STOP" and m.started=invalid)
        end if
    end for
    if CheckRejectedAutomaticBoundary() then CheckRejectedResumeBoundaryTerminal()
    request = PrepareResumeSeasonBoundary()
    navigation = m.player.episodeNavigation
    check_value("Exact related consecutive season is offered only as a loading intent",true,navigation.nextPending=true and navigation.nextSeriesId="season-two" and navigation.nextId="" and m.player.position=42 and m.started=invalid)
    OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
    task=m.lastTask
    check_value("Explicit boundary intent requests only the admitted season",true,task<>invalid and task.control="RUN" and task.request.contentId="season-two" and m.started=invalid)
    NotifySeasonResult(task,{assetData:{contentId:"season-two",seasonNumber:"2",simpleProgramList:[{contentId:"d",seasonNumber:"2",episodeNumber:1,seriesContentId:"season-two"}]}})
    check_value("Exact verified next-season edge preserves prior progress",true,m.started<>invalid and m.started.id="d" and m.started.parent="season-two" and m.player.saved[0]="b" and m.player.saved[1]="season")
    for each cause in ["no-directory","missing-origin","duplicate-id","duplicate-number","gap","foreign-origin","locked","malformed","foreign-scope"]
        request=PrepareResumeSeasonBoundary(cause)
        OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
        check_value("Unverified directory cannot dispatch next season: "+cause,true,m.lastTask=invalid and m.started=invalid and m.player.position=42)
    end for
    for each cause in ["cancel","provider","scope","epoch","foreign-parent","missing-parent","locked-edge","foreign-later-row","duplicate-later-row","late"]
        request=PrepareResumeSeasonBoundary()
        OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
        task=m.lastTask
        owner=m.vodEpisodeSeasonRequest
        data={assetData:{contentId:"season-two",seasonNumber:"2",simpleProgramList:[{contentId:"d",seasonNumber:"2",episodeNumber:1,seriesContentId:"season-two"}]}}
        if cause="cancel" and owner<>invalid then NotifySeasonCancel(owner.dialog,0,"buttonSelected")
        if cause="provider" then m.fixtureProviderConfig.kv="B"
        if cause="scope" then m.fixtureScope="other"
        if cause="epoch" then m.vodEpisodeNavigationEpoch=8
        if cause="foreign-parent" then data.assetData.contentId="foreign"
        if cause="missing-parent" then data.assetData.Delete("contentId")
        if cause="locked-edge" then data.assetData.simpleProgramList[0].isLock=true
        if cause="foreign-later-row" then data.assetData.simpleProgramList.Push({contentId:"e",episodeNumber:2,seriesContentId:"foreign"})
        if cause="duplicate-later-row"
            data.assetData.simpleProgramList.Push({contentId:"e",episodeNumber:2})
            data.assetData.simpleProgramList.Push({contentId:"e",episodeNumber:3})
        end if
        if cause="late" and owner<>invalid then RetireVodEpisodeSeasonRequest()
        NotifySeasonResult(task,data)
        check_value("Rejected boundary leaves resume playback untouched: "+cause,true,task<>invalid and task.control="STOP" and m.started=invalid and m.player.position=42 and m.player.visible)
    end for
end sub

sub CheckRejectedResumeBoundaryTerminal()
    for each cause in ["missing-parent","oversized"]
        for each automatic in [true,false]
            request=PrepareResumeSeasonBoundary()
            if automatic
                m.player.state="finished"
                m.player.receipt=request
                NotifyTerminal("finished",m.player)
            else
                m.player.state="paused"
                OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
            end if
            task=m.lastTask
            owner=m.vodEpisodeSeasonRequest
            data={assetData:{contentId:"season-two",seasonNumber:"2",simpleProgramList:[{contentId:"d",seasonNumber:"2",episodeNumber:1,seriesContentId:"season-two"}]}}
            if cause="missing-parent" then data.assetData.Delete("contentId")
            if cause="oversized"
                for i=1 to 500
                    data.assetData.simpleProgramList.Push({contentId:"synthetic-"+i.ToStr(),seasonNumber:"2",episodeNumber:i+1,seriesContentId:"season-two"})
                end for
            end if
            NotifySeasonResult(task,data)
            NotifySeasonResult(task,{assetData:{contentId:"season-two",seasonNumber:"2",simpleProgramList:[{contentId:"d",seasonNumber:"2",episodeNumber:1,seriesContentId:"season-two"}]}})
            retired=task<>invalid and task.control="STOP" and owner.dialog.close=true and m.vodEpisodeSeasonRequest=invalid and m.started=invalid
            if automatic
                check_value("Rejected "+cause+" closes only consumed automatic completion once",true,retired and m.closes=1 and not m.player.visible)
            else
                check_value("Rejected "+cause+" preserves manual paused source",true,retired and m.closes=0 and m.player.visible and m.player.state="paused" and m.player.position=42)
            end if
        end for
    end for
end sub

function SeasonSceneHasField(key as String) as Boolean
    return m.DoesExist(key)
end function
function v4a37(code as String) as Boolean
    ' Doble del throttle: sólo autoriza la señal sintética de renovación.
    return code = "fixture-renew"
end function
sub PublishSeasonSignal(owner as Object)
    owner.sessionStale = true
    m.renewalSignalled = true
    ' Simula la reentrada en la frontera de escritura de un campo observado.
    RetireVodEpisodeSeasonRequest()
    m.top.scene.dialog = invalid
    m.replaceSeasonOnSignal = false
    request = {epoch:7,contentId:"b",seriesId:"season",targetId:"",targetSeriesId:"next-season",pending:true,direction:"next"}
    OnVodEpisodeAction({owner:m.player,payload:request,GetRoSGNode:EventOwner,GetData:EventPayload})
end sub
sub CheckReplacedSeasonDuringDecode()
    PrepareUnloadedSeason(false)
    old=m.lastTask
    oldDialog=m.vodEpisodeSeasonRequest.dialog
    m.top.scene.HasField=SeasonSceneHasField
    m.top.scene.sessionStale=false
    m.renewalSignalled=false
    m.replaceSeasonOnSignal=true
    NotifySeasonResult(old,FormatJson({returnCode:"fixture-renew"}))
    successor=m.lastTask
    current=m.vodEpisodeSeasonRequest
    check_value("Real parser signals renewal and replacement dispatches",true,m.renewalSignalled and old.control="STOP" and oldDialog.close and successor<>invalid and not successor.IsSameNode(old))
    check_value("Retired decode cannot consume successor season request",true,current<>invalid and current.task.IsSameNode(successor) and successor.control="RUN" and not current.dialog.close and m.started=invalid and m.closes=0)
    data={assetData:{contentId:"next-season",simpleProgramList:[{contentId:"verified"}]}}
    NotifySeasonResult(successor,data)
    NotifySeasonResult(old,data)
    check_value("Successor response alone starts the verified episode",true,m.started<>invalid and m.started.id="verified" and m.started.parent="next-season" and successor.control="STOP" and m.vodEpisodeSeasonRequest=invalid)
end sub
