function SceneForList() as Object
    return m.listScene
end function
function NewListDialog() as Dynamic
    if m.rejectListDialog then return invalid
    m.listDialogSerial++
    return {id:m.listDialogSerial,IsSameNode:SameNode,ObserveField:ObserveTimer,UnobserveField:UnobserveTimer}
end function
function ListField() as String
    return m.fieldName
end function
sub OpenVodEpisodeDetail(item as Object)
    m.openedItem = item
    m.openedSeriesData = m.vodDetailData
end sub
sub ApplyVodEpisodeNavigation(request as Dynamic,automatic as Boolean)
    m.otherNavigation = true
end sub
sub ArrangeSeason()
    ArrangeDetail()
    m.player.state = "playing"
    m.player.miniAdmit = true
    m.vodDetailSeries = {contentId:"parent"}
    m.vodDetailSeriesData = {contentId:"parent",description:"series metadata"}
    m.vodDetailData = m.vodDetailItem
    m.vodDetailSeasons = [{seasonId:"season",loaded:true,episodes:[
        {contentId:"episode",name:"Current"},{contentId:"next",name:"Next"},
        {contentId:"locked",name:"Not admitted",isLock:true},{contentId:"other",name:"Other"},
        {contentId:"duplicate",name:"Duplicate"},{contentId:"duplicate",name:"Duplicate"}]}]
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodEpisodeNavigationEpoch = 7
    m.player.episodeNavigation = {epoch:7,contentId:"episode",seriesId:"season",listAvailable:true}
    m.top.visible = true
    m.top.GetScene = SceneForList
    m.top.listScene = {dialog:invalid}
    m.vodRetainedEpisodeList = invalid
    m.listDialogSerial = 0
    m.openedItem = invalid
    m.otherNavigation = false
    m.rejectListDialog = false
    m.vodDetailLoading = false
    m.vodSeasonRequest = invalid
    m.vodEpisodeSeasonRequest = invalid
end sub
function SeasonListRequest() as Object
    return {direction:"list",epoch:7,contentId:"episode",seriesId:"season",generation:2,attempt:3,rendererEpoch:4}
end function
sub RequestList(request as Dynamic, sender as Object)
    OnVodEpisodeAction({node:sender,data:request,GetRoSGNode:EventNode,GetData:EventData})
end sub
sub ChooseList(dialog as Object, value as Dynamic, fieldName as String)
    OnRetainedEpisodeListAction({node:dialog,data:value,fieldName:fieldName,GetRoSGNode:EventNode,GetData:EventData,GetField:ListField})
end sub
sub Main()
    m.failures = 0
    ArrangeSeason()
    rows = BuildRetainedSeasonRows("episode","season")
    check_value("List contains only ordered unique admitted season episodes", true, rows.Count() = 3 and rows[0].id = "episode" and rows[1].id = "next" and rows[2].id = "other")
    m.vodDetailSeries.name = "Serie"
    m.vodDetailSeasons[0].key = "1"
    m.vodDetailSeasons[0].episodes[0].name = "episode"
    m.vodDetailSeasons[0].episodes[1].name = "Serie T1_7"
    m.vodDetailSeasons[0].episodes[1].episodeNumber = 7
    m.vodDetailSeasons[0].episodes[3].name = ""
    rows = BuildRetainedSeasonRows("episode","season")
    check_value("Retained list hides identifier without inventing ordinal", "Episodio", rows[0].label)
    check_value("Retained list preserves verified episode number", "Episodio 7", rows[1].label)
    check_value("Retained list avoids index fallback after excluded row", "Episodio", rows[2].label)
    check_value("Unknown number does not alter the selected row identity", true, rows[2].id = "other" and rows[2].index = 3)
    ArrangeSeason()
    stale = SeasonListRequest() : stale.epoch = 6
    RequestList(stale,m.player)
    check_value("Stale epoch cannot request a retained pause", 0,m.player.requests)
    RequestList(SeasonListRequest(),{id:"foreign",IsSameNode:SameNode})
    check_value("Foreign player cannot request a retained pause", 0,m.player.requests)
    RequestList(SeasonListRequest(),m.player)
    check_value("Menu event requests pause without showing list or stopping", true, m.player.requests = 1 and m.vodRetainedEpisodeList = invalid and m.player.visible and m.player.control <> "stop")
    ConfirmDetail()
    owner = m.vodRetainedEpisodeList
    check_value("Only confirmed pause shows first bounded page", true, owner <> invalid and owner.dialog.buttons.Count() = 4 and m.player.displayMode = "vod-mini" and m.player.control <> "stop")
    prior = owner.dialog
    ChooseList(prior,2,"buttonSelected")
    nextPage = m.vodRetainedEpisodeList
    check_value("Next page uses new dialog owner and stays paused", true, nextPage <> invalid and nextPage.dialog.buttons[0] = "Other" and not prior.IsSameNode(nextPage.dialog) and m.player.resumes = 0)
    ChooseList(prior,0,"buttonSelected")
    check_value("Retired dialog cannot consume a selection", true, m.vodRetainedEpisodeList.dialog.IsSameNode(nextPage.dialog) and m.player.resumes = 0 and m.openedItem = invalid)
    ChooseList(nextPage.dialog,true,"wasClosed")
    check_value("Cancel resumes the exact retained renderer without stop or start", true, m.player.resumes = 1 and m.player.restores = 1 and m.player.control <> "stop" and m.newStarts = 0 and m.openedItem = invalid)
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    ChooseList(m.vodRetainedEpisodeList.dialog,1,"buttonSelected")
    check_value("Explicit different episode opens only its detail", true, m.openedItem <> invalid and m.openedItem.contentId = "next" and m.player.commits = 1 and m.player.control = "stop" and m.newStarts = 0 and m.openedSeriesData.contentId = "parent")
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    m.vodDetailSeasons[0].episodes[1].isLock = true
    ChooseList(m.vodRetainedEpisodeList.dialog,1,"buttonSelected")
    check_value("Changed parental admission cannot open a stale target", true, m.openedItem = invalid and m.player.resumes = 1 and m.player.control <> "stop")
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    timer = m.vodRetainedPauseTimer
    OnVodRetainedPauseTimeout({node:timer,GetRoSGNode:EventNode})
    check_value("Episode-list pause timeout retires owner without stop", true, m.vodRetainedDetail = invalid and m.vodRetainedEpisodeList = invalid and m.player.visible and m.player.control <> "stop")
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    m.rejectListDialog = true
    ConfirmDetail()
    check_value("Dialog allocation failure resumes without committing or stopping", true, m.player.resumes = 1 and m.player.commits = 0 and m.player.control <> "stop")
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    ChooseList(m.vodRetainedEpisodeList.dialog,0,"buttonSelected")
    check_value("Current episode selection restores without reopening", true, m.player.resumes = 1 and m.openedItem = invalid and m.newStarts = 0)
    ArrangeSeason()
    m.vodDetailSeasons[0].episodes.Push({contentId:"episode"})
    check_value("Ambiguous current episode prohibits list admission", 0,BuildRetainedSeasonRows("episode","season").Count())
    ArrangeSeason()
    m.top.visible = false
    RequestList(SeasonListRequest(),m.player)
    check_value("Hidden Home cannot initiate episode list", 0,m.player.requests)
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    old = m.vodRetainedEpisodeList.dialog
    other = {id:"other-dialog",IsSameNode:SameNode}
    m.top.listScene.dialog = other
    ChooseList(old,true,"wasClosed")
    check_value("Retired list cannot resume beneath another modal", true, m.player.resumes = 0 and m.top.listScene.dialog.IsSameNode(other))
    if IncludeRetainedIdentityCases() then CheckRetainedIdentityCases()
    if IncludeRetainedDialogCases() then CheckRetainedDialogCases()
    print "FAILURES=";m.failures
end sub

sub CheckRetainedIdentityCases()
    ArrangeSeason()
    m.vodDetailSeasons[0].episodes = [{contentId:"episode",name:"Current"},{contentId:"EPISODE",name:"Distinct case"},{contentId:"bad/id",name:"Invalid identity"},{contentId:"next",name:"Next"}]
    rows = BuildRetainedSeasonRows("episode","season")
    check_value("Distinct case-sensitive identities remain in the retained list",true,rows.Count() = 3)
    valid = false
    if rows.Count() = 3 then valid = rows[0].id = "episode" and rows[1].id = "EPISODE" and rows[2].id = "next"
    check_value("Only openable identities are offered in authoritative order",true,valid)
    ArrangeSeason()
    m.vodDetailSeasons[0].episodes.Push({contentId:"bad/id",name:"Invalid identity"})
    rows = BuildRetainedSeasonRows("episode","season")
    check_value("Path-like episode ID is never presented as a selectable action",3,rows.Count())
end sub

sub CheckRetainedDialogCases()
    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    dlg = m.vodRetainedEpisodeList.dialog
    m.top.listScene.dialog = invalid
    ChooseList(dlg,1,"buttonSelected")
    check_value("Detached dialog cannot open another episode",true,m.openedItem = invalid and m.player.control <> "stop")
    check_value("Detached button cannot displace retained list before closure",true,m.vodRetainedEpisodeList <> invalid and m.player.resumes = 0)

    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    dlg = m.vodRetainedEpisodeList.dialog
    dlg.wasClosed = true
    ChooseList(dlg,1,"buttonSelected")
    check_value("Closed dialog selection cannot stop retained video",true,m.openedItem = invalid and m.player.control <> "stop")
    ChooseList(dlg,true,"wasClosed")
    check_value("Terminal notice resumes retained renderer once",true,m.player.resumes = 1 and m.player.control <> "stop" and m.newStarts = 0)
    check_value("Terminal notice retires the episode list",true,m.vodRetainedEpisodeList = invalid)

    ArrangeSeason()
    RequestList(SeasonListRequest(),m.player)
    ConfirmDetail()
    dlg = m.vodRetainedEpisodeList.dialog
    ChooseList(dlg,1,"unrelated")
    check_value("Unknown event field cannot consume retained list",true,m.vodRetainedEpisodeList <> invalid and m.player.resumes = 0)
    ChooseList(dlg,-1,"buttonSelected")
    check_value("Invalid button index cannot consume retained list",true,m.vodRetainedEpisodeList <> invalid and m.player.resumes = 0)
    ChooseList(dlg,true,"wasClosed")
    check_value("Closing the list restores video, not another episode",true,m.player.resumes = 1 and m.openedItem = invalid and m.player.control <> "stop")
end sub
