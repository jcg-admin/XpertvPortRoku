function SameTask(other as Object) as Boolean
    return m.serial = other.serial
end function
function ObserveTask(field as String, callback as String) as Boolean
    return true
end function
sub UnobserveTask(field as String)
end sub
function Api_OpTask(op as String, args as Object) as Object
    if IncludeSearchComposite()
        m.compositeRequests.Push({operation:op,args:args})
    end if
    m.requests.Push(args.contentId)
    return {serial:m.requests.Count(), IsSameNode:SameTask, ObserveField:ObserveTask, UnobserveField:UnobserveTask}
end function
function Sender() as Object
    return m.task
end function
function ReadPayload() as Dynamic
    return m.payload
end function
function Reply(task as Object, payload as Dynamic) as Object
    return {task:task, payload:payload, GetRoSGNode:Sender, GetData:ReadPayload}
end function
function Api_ParseOp(payload as Dynamic) as Dynamic
    return payload
end function
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
function FirstImageUrl(item as Object) as String
    return SafeStr(item.posterUrl)
end function
sub RenderVodDetail()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailProbe()
end sub
sub ProbeDetailItemCodec(item as Object, seriesMode as Boolean, seriesId as String)
end sub
sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.played = {chapter:item.contentId, parent:seriesId}
end sub
sub SetFocus(value as Boolean)
end sub
function Children(count as Integer, offset as Integer) as Object
    return []
end function
sub RemoveChildren(nodes as Object)
end sub
function v4a21() as Dynamic
    return m.fixtureProviderConfig
end function
function v4a21_activeKv() as String
    if m.fixtureProviderConfig = invalid then return ""
    return m.fixtureProviderConfig.kv
end function
function v4a25() as Dynamic
    return m.fixtureProviderSession
end function
sub BeginFixtureDetailView()
    ' Una vista nueva simulada conserva el mismo contrato de OpenVodDetail.
    m.vodDetailViewContext = {scope:CurrentWatchScope(), catalogContext:CurrentPortalCatalogContext()}
    m.vodDetailContextRetired = false
end sub
sub Main()
    m.fixtureProviderConfig = {kv:"base"}
    m.failures = 0
    m.requests = []
    if IncludeSeasonIdentity()
        CheckSeasonIdentity()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeSearchComposite()
        CheckSearchDetailComposite()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeDetailCoalescing()
        CheckDetailCoalescing()
        if IncludeDetailProvider() then CheckDetailProvider()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeMetadataCache()
        CheckMetadataCache()
        if IncludeMetadataProvider() then CheckMetadataProviderCache()
        print "FAILURES="; m.failures
        return
    end if
    if IncludeHorizontalRail()
        CheckHorizontalRail()
        print "FAILURES="; m.failures
        return
    end if
    m.vodDetailItem = {contentId:"series-root",posterUrl:"series-art"}
    m.vodDetailSeries = m.vodDetailItem
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = []
    m.vodErrorActive = false
    m.content = {} : m.rail = {} : m.top = {SetFocus:SetFocus}
    m.vodDetailOverlay = {GetChildren:Children, RemoveChildren:RemoveChildren}
    m.vodDetailReqType = "0"
    StartVodDetailRequest("series-root", "0")
    listing = {assetData:{description:"synthetic-private description", synopsis:"synthetic-private synopsis", posterUrl:"https://fixture.invalid/image", seasonNumber:1, simpleProgramList:[{contentId:"embedded-locked",seasonNumber:1,isLock:true},{contentId:"embedded-restricted",seasonNumber:1,restricted:"1"},{contentId:"chapter-one",seasonNumber:1,posterUrl:"episode-art"},{contentId:"embedded-malformed",seasonNumber:1,restricted:{bad:true}}],sameSeasonSeriesList:[{contentId:"series-root",seasonNumber:1},{contentId:"season-two",seasonNumber:2},{contentId:"season-three",seasonNumber:3},{contentId:"blocked",seasonNumber:3,isLock:true}]}}
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, listing))
    check_value("The directory adds a remote season but excludes locked seasons", true, m.vodDetailSeasons.Count() = 3)
    check_value("Only the eligible embedded chapter stays available without a request", true, m.vodDetailSeasons[0].episodes.Count() = 1 and m.vodDetailSeasons[0].episodes[0].contentId = "chapter-one" and FormatJson(m.requests) = "[""series-root""]" and m.vodDetailSeasons[0].episodes[0].posterUrl = "episode-art")
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    retired = m.vodDetailRequestOwner
    check_value("Selecting a season requests its ID, not a chapter ID", true, retired <> invalid and m.requests.Peek() = "season-two")
    HandleVodDetailKey("up")
    if retired <> invalid then OnVodDetailResp(Reply(retired,{assetData:{contentId:"season-two",simpleProgramList:[{contentId:"stale"}]}}))
    check_value("Cancel releases the transfer and its late response cannot publish", true, retired <> invalid and retired.control = "STOP" and m.vodDetailRequestOwner = invalid and m.vodDetailRegion = "seasons" and (m.vodDetailSeasons.Count() > 1 and m.vodDetailSeasons[1].episodes.Count() = 0))
    HandleVodDetailKey("OK")
    retry = m.vodDetailRequestOwner
    if retry <> invalid then OnVodDetailResp(Reply(retry,{assetData:{contentId:"other-season",simpleProgramList:[{contentId:"wrong"}]}}))
    check_value("A mismatched response leaves the selected season retryable", true, retry <> invalid and m.vodDetailRegion = "seasons" and (m.vodDetailSeasons.Count() > 1 and m.vodDetailSeasons[1].episodes.Count() = 0))
    HandleVodDetailKey("OK")
    current = m.vodDetailRequestOwner
    if current <> invalid then OnVodDetailResp(Reply(current,{assetData:{contentId:"season-two",simpleProgramList:[{contentId:"chapter-two"},{contentId:"blocked-chapter",restricted:"1"}]}}))
    check_value("The owned season publishes only eligible chapters", true, current <> invalid and m.vodDetailRegion = "episodes" and m.vodDetailSeasons[1].episodes.Count() = 1 and m.vodDetailSeasons[1].episodes[0].contentId = "chapter-two" and m.vodDetailSeasons[1].episodes[0].posterUrl = "https://fixture.invalid/image")
    if current <> invalid
        HandleVodDetailKey("OK")
        StartVodDetailPlayback()
    end if
    check_value("Playback keeps chapter and selected season parent IDs separate", true, m.played <> invalid and m.played.chapter = "chapter-two" and m.played.parent = "season-two")
    check_value("Loading a season does not change the series title owner", "series-root", m.vodDetailSeries.contentId)
    if current <> invalid
        ReturnToVodSeriesDetail()
        HandleVodDetailKey("up")
        requestCount = m.requests.Count()
        HandleVodDetailKey("OK")
        check_value("Reopening the loaded season reuses its cached chapters", true, m.requests.Count() = requestCount and m.vodDetailRegion = "episodes")
        HandleVodDetailKey("up")
        HandleVodDetailKey("right")
        HandleVodDetailKey("OK")
        closing = m.vodDetailRequestOwner
        HandleVodDetailKey("back")
        if closing <> invalid then OnVodDetailResp(Reply(closing,{assetData:{contentId:"season-three",simpleProgramList:[{contentId:"late-on-close"}]}}))
        check_value("Closing a series retires its pending season without reopening detail", true, closing <> invalid and closing.control = "STOP" and m.vodDetailMode = "" and m.vodSeasonRequest = invalid and m.vodDetailSeasons[2].episodes.Count() = 0)
    else
        check_value("Reopening the loaded season reuses its cached chapters", true, false)
        check_value("Closing a series retires its pending season without reopening detail", true, false)
    end if
    BeginFixtureDetailView()
    m.vodDetailMode = "movie"
    m.vodDetailItem = {contentId:"synthetic-private", synopsis:"synthetic-private fallback"}
    m.vodDetailReqType = "1"
    StartVodDetailRequest("synthetic-private", "1")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, {assetData:{description:"  "}}))
    CheckSeasonEpisodeFocus()
    if IncludeDuplicateSeasonDirectory() then CheckDuplicateSeasonDirectory()
    if IncludeEmptySeasonFocus() then CheckEmptySeasonFocus()
    if IncludeMalformedSeason() then CheckMalformedSeasonCanRetry()
    if IncludeEpisodeArtworkFallback() then CheckEpisodeArtworkFallback()
    if IncludeArtworkChain() then CheckArtworkChain()
    if IncludeSeasonOrder() then CheckSeasonOrder()
    if IncludeSeasonOwnership() then CheckSeasonNumberOwnership()
    if IncludeEpisodeOrder() then CheckEpisodeOrder()
    print "FAILURES=";m.failures
end sub

sub CheckSeasonEpisodeFocus()
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailLoading = false
    shared = {contentId:"chapter-shared",name:"Same title"}
    selected = {contentId:"chapter-chosen",name:"Same title"}
    third = {contentId:"chapter-third",name:"Another title"}
    m.vodDetailSeasons = [
        {seasonId:"one",loaded:true,episodes:[shared, selected, third]},
        {seasonId:"two",loaded:true,episodes:[{contentId:"chapter-other"}, shared]}
    ]
    count = m.requests.Count()
    HandleVodDetailKey("OK")
    HandleVodDetailKey("right")
    HandleVodDetailKey("up")
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    check_value("A second season uses its own focus, even with an overlapping episode ID", true, m.vodDetailEpisodeIdx = 0 and m.vodDetailSeasons[1].episodes[m.vodDetailEpisodeIdx].contentId = "chapter-other")
    HandleVodDetailKey("up")
    HandleVodDetailKey("left")
    HandleVodDetailKey("OK")
    check_value("Returning to a cached season remembers the selected episode", true, m.vodDetailEpisodeIdx = 1 and m.vodDetailSeasons[0].episodes[m.vodDetailEpisodeIdx].contentId = "chapter-chosen")
    HandleVodDetailKey("up")
    m.vodDetailSeasons[0].episodes = [third, shared, selected]
    HandleVodDetailKey("down")
    check_value("Focus resolves the episode by ID rather than old index or title", true, m.vodDetailEpisodeIdx = 2 and m.vodDetailRegion = "episodes" and m.requests.Count() = count)
end sub

sub CheckDuplicateSeasonDirectory()
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"selected-season"}
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = []
    m.vodDetailReqType = "0"
    StartVodDetailRequest("selected-season", "0")
    firstOwner = m.vodDetailRequestOwner
    listing = {assetData:{simpleProgramList:[{contentId:"loaded-chapter",seasonNumber:2}],sameSeasonSeriesList:[{contentId:"selected-season",seasonNumber:2},{contentId:"selected-season",seasonNumber:2},{contentId:"other-season",seasonNumber:3}]}}
    OnVodDetailResp(Reply(firstOwner, listing))
    for each season in m.vodDetailSeasons
        if season.seasonId = "selected-season" then exit for
        HandleVodDetailKey("right")
    end for
    active = m.vodDetailSeasons[m.vodDetailSeasonIdx]
    check_value("Duplicate entries for one season ID do not split its loaded episodes", true, m.vodDetailSeasons.Count() = 2 and active.seasonId = "selected-season" and active.loaded = true)
    count = m.requests.Count()
    HandleVodDetailKey("OK")
    check_value("Opening that season reuses its existing chapters", true, m.vodDetailRegion = "episodes" and m.requests.Count() = count and active.episodes.Count() = 1 and active.episodes[0].contentId = "loaded-chapter")
end sub

sub CheckEmptySeasonFocus()
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"series-empty-season"}
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [
        {seasonId:"empty-season",loaded:false,episodes:[]},
        {seasonId:"available-season",loaded:true,episodes:[{contentId:"chapter-available"}]}
    ]
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, {assetData:{contentId:"empty-season",simpleProgramList:[]}}))
    check_value("An empty season response leaves focus on the season row", "seasons", m.vodDetailRegion)
    count = m.requests.Count()
    HandleVodDetailKey("down")
    check_value("Confirming the cached empty season keeps focus without another request", true, m.vodDetailRegion = "seasons" and m.requests.Count() = count)
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    check_value("Right and OK can enter the adjacent season without pressing Left first", true, m.vodDetailSeasonIdx = 1 and m.vodDetailRegion = "episodes")
end sub

sub CheckMalformedSeasonCanRetry()
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"series-malformed-case"}
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [{seasonId:"season-malformed-case",loaded:false,episodes:[]},{seasonId:"season-restricted-case",loaded:false,episodes:[]}]
    HandleVodDetailKey("OK")
    first = m.vodDetailRequestOwner
    bad = [17,{contentId:{nested:"bad"}},{contentId:"ambiguous",restricted:{nested:"bad"}}]
    OnVodDetailResp(Reply(first, {assetData:{contentId:"season-malformed-case",simpleProgramList:bad}}))
    check_value("A nonempty malformed episode list stays retryable and keeps season focus", true, m.vodDetailSeasons[0].failed and not m.vodDetailSeasons[0].loaded and m.vodDetailSeasons[0].episodes.Count() = 0 and m.vodDetailRegion = "seasons")
    HandleVodDetailKey("OK")
    retry = m.vodDetailRequestOwner
    check_value("OK starts a fresh task for the same selected season", true, retry <> invalid and not retry.IsSameNode(first) and m.requests.Peek() = "season-malformed-case")
    if retry <> invalid
        OnVodDetailResp(Reply(first, {assetData:{simpleProgramList:[{contentId:"retired"}]}}))
        OnVodDetailResp(Reply(retry, {assetData:{simpleProgramList:[17,{contentId:"recovered"}]}}))
    end if
    check_value("Only the retry publishes its eligible chapter and enters episodes", true, m.vodDetailRegion = "episodes" and m.vodDetailSeasons[0].episodes.Count() = 1 and m.vodDetailSeasons[0].episodes[0].contentId = "recovered")
    m.vodDetailRegion = "seasons"
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, {assetData:{simpleProgramList:[{contentId:"blocked",isLock:true}]}}))
    check_value("A correctly restricted episode stays hidden and does not force retry", true, m.vodDetailSeasons[1].loaded and not m.vodDetailSeasons[1].failed and m.vodDetailSeasons[1].episodes.Count() = 0 and m.vodDetailRegion = "seasons")
end sub

sub CheckEpisodeArtworkFallback()
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"art-title"}
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = []
    m.vodDetailLoading = false
    m.vodDetailReqType = "0"
    StartVodDetailRequest("art-title", "0")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, {assetData:{posterUrl:"title-art",simpleProgramList:[{contentId:"artless",seasonNumber:1},{contentId:"specific",seasonNumber:1,posterUrl:"chapter-art"},{contentId:"blocked",seasonNumber:1,isLock:true}],sameSeasonSeriesList:[{contentId:"art-title",seasonNumber:1},{contentId:"art-season",seasonNumber:2},{contentId:"no-art-season",seasonNumber:3}]}}))
    check_value("Missing chapter artwork inherits owned title detail artwork", "title-art", m.vodDetailSeasons[0].episodes[0].posterUrl)
    check_value("Chapter own artwork and restrictions remain authoritative", true, m.vodDetailSeasons[0].episodes.Count() = 2 and m.vodDetailSeasons[0].episodes[1].posterUrl = "chapter-art")
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"art-season",posterUrl:"season-art",simpleProgramList:[{contentId:"season-chapter"}]}}))
    check_value("Remote season art precedes title fallback", "season-art", m.vodDetailSeasons[1].episodes[0].posterUrl)
    HandleVodDetailKey("up")
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"no-art-season",simpleProgramList:[{contentId:"another-chapter"}]}}))
    check_value("Remote season without artwork inherits retained title detail", "title-art", m.vodDetailSeasons[2].episodes[0].posterUrl)
end sub

sub CheckSeasonOrder()
    BeginFixtureDetailView()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"season-ten"}
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = []
    m.vodDetailLoading = false
    m.vodDetailReqType = "0"
    StartVodDetailRequest("season-ten", "0")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, {assetData:{simpleProgramList:[{contentId:"chapter-ten",seasonNumber:10}],sameSeasonSeriesList:[{contentId:"season-ten",seasonNumber:10},{contentId:"season-two",seasonNumber:2},{contentId:"season-unknown"},{contentId:"season-one",seasonNumber:1},{contentId:"season-three",seasonNumber:"03"},{contentId:"season-special",seasonNumber:"Especial"},{contentId:"season-restricted",seasonNumber:4,isLock:true}]}}))
    ids = []
    for each season in m.vodDetailSeasons
        ids.Push(season.seasonId)
    end for
    check_value("Visible numeric seasons are ordered naturally with unknowns kept last", "season-one,season-two,season-three,season-ten,season-unknown,season-special", ids.Join(","))
    found = false
    for each season in m.vodDetailSeasons
        if season.seasonId = "season-ten" then found = season.loaded = true and season.episodes[0].contentId = "chapter-ten"
    end for
    check_value("Reordering does not detach cached chapters or admit locked seasons", true, found and ids.Count() = 6)
    HandleVodDetailKey("OK")
    check_value("Opening the first visible season resolves its actual ID", true, m.vodDetailRequestOwner <> invalid and m.requests.Peek() = "season-one")
end sub

sub CheckEpisodeOrder()
    grouped = BuildVodSeasonGroups([{contentId:"ten",season:"special",episodeNumber:10},{contentId:"one",season:"bonus",episodeNumber:1},{contentId:"two",season:"special",episodeNumber:2}], EpisodeSeasonKey)
    check_value("Ordering chapters preserves first-seen unknown season groups", true, grouped[0].key = "special" and grouped[1].key = "bonus" and grouped[0].episodes[0].contentId = "two")
    m.requests = []
    m.vodDetailItem = {contentId:"series-root"} : m.vodDetailSeries = m.vodDetailItem
    BeginFixtureDetailView()
    m.vodDetailMode = "series" : m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [] : m.vodSeasonRequest = invalid
    m.vodDetailReqType = "0"
    StartVodDetailRequest("series-root", "0")
    data = {assetData:{simpleProgramList:[{contentId:"ten",seasonNumber:1,seriesNumber:10},{contentId:"unknown",seasonNumber:1},{contentId:"two",seasonNumber:1,seriesNumber:"02"},{contentId:"same-number",seasonNumber:1,episodeNumber:2},{contentId:"locked",seasonNumber:1,episodeNumber:1,isLock:true}],sameSeasonSeriesList:[{contentId:"series-root",seasonNumber:1},{contentId:"second-season",seasonNumber:2}]}}
    OnVodDetailResp(Reply(m.vodDetailRequestOwner, data))
    ids = []
    for each ep in m.vodDetailSeasons[0].episodes
        ids.Push(ep.contentId)
    end for
    check_value("Embedded chapters sort by numeric number with stable equal and unknown order", "two,same-number,ten,unknown", ids.Join(","))
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"second-season",simpleProgramList:[{contentId:"later",seriesNumber:10},{contentId:"earlier",episodeNumber:3}]}}))
    ids = []
    for each ep in m.vodDetailSeasons[1].episodes
        ids.Push(ep.contentId)
    end for
    check_value("Owned remote season uses the same ordering", "earlier,later", ids.Join(","))
    HandleVodDetailKey("OK")
    StartVodDetailPlayback()
    check_value("Opening ordered episode still uses exact season and chapter IDs", true, m.played.chapter = "earlier" and m.played.parent = "second-season")
end sub

sub RetireVodDetailPoster()
end sub

sub CheckHorizontalRail()
    BeginFixtureDetailView()
    m.vodDetailMode = "series" : m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailLoading = false : m.vodErrorActive = false
    m.vodDetailSeries = {contentId:"root"}
    m.vodDetailSeasons = [{seasonId:"first",loaded:true,episodes:[{contentId:"a"}]}, {seasonId:"second",loaded:false,episodes:[]}, {seasonId:"third",loaded:true,episodes:[{contentId:"c"}]}]
    HandleVodDetailKey("right")
    check_value("Right changes selected season without loading it", true, m.vodDetailSeasonIdx = 1 and m.vodDetailRegion = "seasons" and m.requests.Count() = 0)
    HandleVodDetailKey("down")
    request = m.vodDetailRequestOwner
    correct = false
    if request <> invalid then correct = m.requests.Peek() = "second"
    check_value("Down loads the selected season ID", true, correct)
    HandleVodDetailKey("right")
    check_value("Moving right cancels the old request", true, m.vodDetailRequestOwner = invalid and m.vodDetailSeasonIdx = 2)
    if request <> invalid then OnVodDetailResp(Reply(request,{assetData:{simpleProgramList:[{contentId:"late"}]}}))
    check_value("The retired response cannot populate a different season", true, m.vodDetailSeasons[1].episodes.Count() = 0 and m.vodDetailSeasons[2].episodes.Count() = 1)
    HandleVodDetailKey("OK")
    check_value("OK enters the cached selected season", true, m.vodDetailSeasonIdx = 2 and m.vodDetailRegion = "episodes")
    HandleVodDetailKey("up")
    check_value("Up from first chapter returns to the season rail", "seasons", m.vodDetailRegion)
    HandleVodDetailKey("right")
    check_value("The rail does not wrap beyond its final season", 2, m.vodDetailSeasonIdx)
end sub


function CurrentWatchScope() as Dynamic
    return m.testScope
end function
function IsHomeShelf(shelf = "continue" as String) as Boolean
    return false
end function

sub CheckMetadataCache()
    m.testScope = "v1:" + String(64, "a")
    m.NAV = [{id:"series"}] : m.navIdx = 0
    m.content = {} : m.rail = {} : m.top = {SetFocus:SetFocus}
    m.vodDetailOverlay = {GetChildren:Children, RemoveChildren:RemoveChildren}
    title = {contentId:"title",programType:"teleplay"}
    OpenVodDetail(title)
    stale = m.vodDetailRequestOwner
    data = {assetData:{title:"Series title",simpleProgramList:[{contentId:"first",seasonNumber:1}],sameSeasonSeriesList:[{contentId:"title",seasonNumber:1},{contentId:"second",seasonNumber:2}]}}
    OnVodDetailResp(Reply(stale,data))
    check_value("First series metadata uses the service", 1, m.requests.Count())
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"second",simpleProgramList:[{contentId:"second-episode",name:"Second episode"}]}}))
    check_value("First season request admits its exact child", "second-episode", m.vodDetailSeasons[1].episodes[0].contentId)
    m.vodDetailSeasons[1].episodes[0].name = "mutated"
    CloseVodDetail()
    OpenVodDetail(title)
    check_value("Reopen same scoped title uses retained metadata with no request", true, m.requests.Count() = 2 and m.vodDetailRequestOwner = invalid and m.vodDetailData <> invalid)
    if m.vodDetailRequestOwner <> invalid then OnVodDetailResp(Reply(m.vodDetailRequestOwner,data))
    check_value("Reopened series still identifies its two seasons", 2, m.vodDetailSeasons.Count())
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    check_value("Reopen same season takes no additional request", true, m.requests.Count() = 2 and m.vodDetailRequestOwner = invalid)
    if m.vodDetailRequestOwner <> invalid then OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"second",simpleProgramList:[{contentId:"second-episode",name:"Second episode"}]}}))
    check_value("Cached episode is isolated from later row mutation", "Second episode", m.vodDetailSeasons[1].episodes[0].name)
    CloseVodDetail()
    m.testScope = "v1:" + String(64, "b")
    OpenVodDetail(title)
    check_value("Changed scope requests its own metadata", true, m.vodDetailRequestOwner <> invalid)
    old = m.vodDetailRequestOwner
    m.testScope = "v1:" + String(64, "c")
    OnVodDetailResp(Reply(old,data))
    check_value("Metadata response after scope change cannot publish", true, m.vodDetailData = invalid and m.vodDetailSeasons.Count() = 0)
    CloseVodDetail()
    m.testScope = "v1:" + String(64, "a")
    OpenVodDetail(title)
    check_value("Returning to retired scope cannot reuse old entries", true, m.vodDetailRequestOwner <> invalid)
    OnVodDetailResp(Reply(stale,data))
    check_value("Late old task cannot consume the replacement task", true, m.vodDetailRequestOwner <> invalid and m.vodDetailData = invalid)
    CloseVodDetail()
    m.NAV = [{id:"movies"}]
    movie = {contentId:"movie",programType:"movie"}
    OpenVodDetail(movie)
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"movie",name:"A movie",description:"A synopsis",url:"https://fixture.invalid/video.m3u8",license:{token:"private-marker"},posterUrl:"https://fixture.invalid/image.jpg"}}))
    serialized = FormatJson(m.vodMetadataCache)
    check_value("Only approved display metadata survives in retained cache", true, Instr(1,serialized,"private-marker") = 0 and Instr(1,serialized,"video.m3u8") = 0 and Instr(1,serialized,"A synopsis") > 0)
    CloseVodDetail()
    count = m.requests.Count()
    OpenVodDetail(movie)
    check_value("Movie detail uses the same scoped cache without payload routes", true, count = m.requests.Count() and m.vodDetailData.description = "A synopsis" and m.vodDetailData.url = invalid)
    CloseVodDetail()
    for each entry in m.vodMetadataCache
        entry.at = entry.at - 121
    end for
    OpenVodDetail(movie)
    check_value("Expired metadata starts a fresh request", true, m.vodDetailRequestOwner <> invalid and m.requests.Count() = count + 1)
    OnVodDetailError(Reply(m.vodDetailRequestOwner,invalid))
    check_value("Error retry goes directly to the service", true, m.vodDetailRequestOwner <> invalid and m.requests.Count() = count + 2)
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"movie",description:"New synopsis"}}))
    CloseVodDetail()
    OpenVodDetail(movie)
    check_value("A fresh admitted response replaces the expired snapshot", true, m.vodDetailRequestOwner = invalid and m.vodDetailData.description = "New synopsis")
    CloseVodDetail()
    for i = 1 to 5
        id = "movie-" + i.ToStr()
        OpenVodDetail({contentId:id})
        OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:id,description:"Another synopsis"}}))
        CloseVodDetail()
    end for
    check_value("Cache never retains more than four entries", 4, m.vodMetadataCache.Count())
    OpenVodDetail({contentId:"movie-1"})
    check_value("Least recently written entry was evicted", true, m.vodDetailRequestOwner <> invalid)
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"movie-1",description:String(8193,"x")}}))
    CloseVodDetail()
    OpenVodDetail({contentId:"movie-1"})
    check_value("Oversized field is not retained", true, m.vodDetailRequestOwner <> invalid)
    CloseVodDetail()
    m.NAV = [{id:"series"}]
    OpenVodDetail({contentId:"other-series",programType:"teleplay"})
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{simpleProgramList:[{contentId:"other-first",seasonNumber:1}],sameSeasonSeriesList:[{contentId:"other-series",seasonNumber:1},{contentId:"other-second",seasonNumber:2}]}}))
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    OnVodDetailResp(Reply(m.vodDetailRequestOwner,{assetData:{contentId:"other-second",_homeContinueScope:"v1:"+String(64,"b"),simpleProgramList:[{contentId:"foreign-episode"}]}}))
    season = m.vodDetailSeasons[1]
    check_value("Season with contradictory ownership marker cannot publish",true,season.failed=true and season.episodes.Count()=0)
    check_value("Foreign season metadata cannot enter cache",true,Instr(1,FormatJson(m.vodMetadataCache),"foreign-episode")=0)
    CloseVodDetail()
    m.NAV = [{id:"movies"}]
    projected = VodCacheMetadataRow({contentId:"restored-page",programType:"movie",type:"1",contentVersion:"version-2",url:"https://fixture.invalid/stream.m3u8",license:{token:"private"}},false)
    restored = ParseJson(FormatJson(projected))
    OpenVodDetail(restored)
    check_value("Projected restored page opens fresh detail by exact identity", true,m.vodDetailRequestOwner <> invalid and m.requests[m.requests.Count()-1]="restored-page" and m.vodDetailReqType="1" and restored.url=invalid and restored.license=invalid)


end sub

sub CheckDetailCoalescing()
    m.testScope="v1:"+String(64,"a")
    m.NAV=[{id:"vod"}] : m.navIdx=0 : m.catIdx=2
    m.content={} : m.rail={} : m.top={SetFocus:SetFocus}
    m.vodDetailOverlay={GetChildren:Children,RemoveChildren:RemoveChildren}
    movie={contentId:"same",programType:"movie",contentVersion:"v1"}
    OpenVodDetail(movie)
    first=m.vodDetailRequestOwner
    count=m.requests.Count()
    OpenVodDetail({contentId:"same",programType:"movie",contentVersion:"v1"})
    check_value("Duplicate opening retains the exact existing request",true,m.requests.Count()=count and first.IsSameNode(m.vodDetailRequestOwner) and first.control="RUN")
    old=m.vodDetailRequestOwner
    count=m.requests.Count()
    OpenVodDetail({contentId:"same",programType:"movie",contentVersion:"v2"})
    check_value("Changed version retires and opens a fresh request",true,m.requests.Count()=count+1 and old.control="STOP" and not old.IsSameNode(m.vodDetailRequestOwner))
    latest=m.vodDetailRequestOwner
    OnVodDetailResp(Reply(old,{assetData:{description:"Stale"}}))
    check_value("Retired version cannot consume its successor",true,m.vodDetailRequestOwner.IsSameNode(latest) and m.vodDetailData=invalid)
    count=m.requests.Count()
    OpenVodDetail({contentId:"same",programType:"teleplay",contentVersion:"v2"})
    check_value("Same title ID with a distinct detail kind is not coalesced",true,m.requests.Count()=count+1 and m.vodDetailReqType="0")
    old=m.vodDetailRequestOwner
    m.testScope="v1:"+String(64,"b")
    count=m.requests.Count()
    OpenVodDetail({contentId:"same",programType:"teleplay",contentVersion:"v2"})
    check_value("Changed technical context cannot reuse prior request",true,m.requests.Count()=count+1 and old.control="STOP" and not old.IsSameNode(m.vodDetailRequestOwner))
    old=m.vodDetailRequestOwner
    CloseVodDetail()
    count=m.requests.Count()
    OpenVodDetail({contentId:"same",programType:"teleplay",contentVersion:"v2"})
    check_value("Closing and reopening explicitly starts a new request",true,m.requests.Count()=count+1 and old.control="STOP" and not old.IsSameNode(m.vodDetailRequestOwner))
    old=m.vodDetailRequestOwner
    count=m.requests.Count()
    OnVodDetailError(Reply(old,invalid))
    check_value("Owned error still admits the existing explicit retry",true,m.requests.Count()=count+1 and old.control="STOP" and not old.IsSameNode(m.vodDetailRequestOwner))
    retry=m.vodDetailRequestOwner
    count=m.requests.Count()
    OpenVodDetail({contentId:"same",programType:"teleplay",contentVersion:"v2"})
    check_value("Duplicate opening cannot displace the active error retry",true,m.requests.Count()=count and retry.IsSameNode(m.vodDetailRequestOwner))
    old=m.vodDetailRequestOwner
    OnVodDetailResp(Reply(old,{assetData:{contentId:"same",sameSeasonSeriesList:[{contentId:"same",seasonNumber:1},{contentId:"second",seasonNumber:2}]}}))
    m.vodDetailSeasonIdx=1
    EnterVodSeasonEpisodes()
    season=m.vodDetailRequestOwner
    check_value("Season owns a different request from primary detail",true,season<>invalid and m.vodSeasonRequest<>invalid)
    OpenVodDetail({contentId:"same",programType:"teleplay",contentVersion:"v2"})
    check_value("Primary detail opening retires rather than coalesces season task",true,season.control="STOP" and m.vodSeasonRequest=invalid)
end sub

sub CheckArtworkChain()
    series = {contentId:"series",posterUrl:"series-art"}
    season = {contentId:"season",posterUrl:"season-art"}
    parent = {contentId:"series",posterUrl:"parent-art"}
    raw = [{contentId:"owned",posterUrl:"own-art"},{contentId:"missing"},{contentId:"restricted",isLock:true}]
    rows = AdmitVodEpisodes(raw,series,HasPlayableEpisodeId,IsAvailableVodSeasonRow,FirstImageUrl,season,parent)
    check_value("Admitted episode artwork retains own priority", "own-art", rows[0].posterUrl)
    chain = rows[0].posterList
    ordered = false
    if Type(chain) = "roArray" and chain.Count() = 3
        ordered = chain[0].fileUrl = "season-art" and chain[1].fileUrl = "parent-art" and chain[2].fileUrl = "series-art"
    end if
    check_value("Owned fallback chain survives failure of chapter artwork", true, ordered)
    check_value("Projection does not mutate provider rows or admit restricted episodes", true, raw[0].posterList = invalid and raw[1].posterUrl = invalid and rows.Count() = 2)
    denied = {contentId:"season",posterUrl:"locked-art",isLock:true}
    rows = AdmitVodEpisodes([{contentId:"next",posterUrl:"own-art"}],series,HasPlayableEpisodeId,IsAvailableVodSeasonRow,FirstImageUrl,denied,parent)
    chain = rows[0].posterList
    safe = false
    if Type(chain) = "roArray" and chain.Count() = 2 then safe = chain[0].fileUrl = "parent-art" and chain[1].fileUrl = "series-art"
    check_value("Restricted fallback metadata is not projected", true, safe)
end sub

sub CheckSeasonNumberOwnership()
    season = {key:"02",seasonId:"season-two"}
    check_value("Equivalent numeric aliases identify the same season", true, VodExplicitSeasonNumberMatches({seasonNumber:2,season:"02",seasonNum:2},season))
    check_value("A later conflicting season alias is rejected", false, VodExplicitSeasonNumberMatches({seasonNumber:2,season:3},season))
    check_value("A conflicting final alias is rejected", false, VodExplicitSeasonNumberMatches({seasonNumber:2,seasonNum:2,seriesNo:3},season))
    check_value("A malformed later alias is rejected", false, VodExplicitSeasonNumberMatches({seasonNumber:2,seasonNo:{bad:true}},season))
    check_value("An unknown first alias is rejected", false, VodExplicitSeasonNumberMatches({seasonNumber:"special",season:2},season))
    check_value("Unknown labels do not prove numeric season ownership", false, VodExplicitSeasonNumberMatches({seasonNumber:"special"},{key:"unknown"}))
    check_value("A number cannot prove an unknown season", false, VodExplicitSeasonNumberMatches({seasonNumber:2},{key:"unknown"}))
    check_value("Missing aliases do not invent a season", true, VodExplicitSeasonNumberMatches({},season))
    check_value("An empty alias does not override a valid number", true, VodExplicitSeasonNumberMatches({seasonNumber:"",season:2},season))
    rows = [{contentId:"chapter",episodeNumber:1,seasonNumber:2,season:"02"}]
    check_value("A verified season boundary retains the episode identity", "chapter", ResolveVodRawSeasonBoundary(rows,season,1,HasPlayableEpisodeId,IsAvailableVodSeasonRow))
    rows = [{contentId:"foreign",episodeNumber:1,seasonNumber:2,season:3}]
    check_value("Contradictory season aliases cannot choose a playback target", true, ResolveVodRawSeasonBoundary(rows,season,1,HasPlayableEpisodeId,IsAvailableVodSeasonRow)=invalid)
end sub

sub CheckMetadataProviderCache()
    CloseVodDetail()
    m.testScope = "v1:" + String(64,"a")
    m.vodMetadataCache = invalid
    m.fixtureProviderConfig = {kv:"A"}
    m.fixtureProviderSession = {portalCode:"provider",token:"old-token"}
    title = {contentId:"series-a",programType:"teleplay"}
    season = VodMetadataCacheKey("season",title,"season-a","0")
    RememberVodMetadataCache(season,{contentId:"season-a",simpleProgramList:[{contentId:"episode-a"}]})
    detail = VodMetadataCacheKey("detail",title,"series-a","0")
    RememberVodMetadataCache(detail,{contentId:"series-a",description:"Provider A"})
    check_value("Same technical context restores its cached season",true,ReadVodMetadataCache(season)<>invalid)
    m.fixtureProviderSession.token = "new-token"
    check_value("Token renewal keeps valid season metadata",true,ReadVodMetadataCache(season)<>invalid)
    m.fixtureProviderConfig.kv = "B"
    bSeason = VodMetadataCacheKey("season",title,"season-a","0")
    check_value("A and B configuration distinguish same season key",true,bSeason<>season)
    check_value("B cannot directly read retired A key",true,ReadVodMetadataCache(season)=invalid)
    check_value("B misses its new season without deleting A",true,ReadVodMetadataCache(bSeason)=invalid and m.vodMetadataCache.Count()=2)
    m.NAV=[{id:"series"}]
    OpenVodDetail(title)
    check_value("Opening same series on B goes to provider, not A detail",true,m.vodDetailRequestOwner<>invalid and m.vodDetailData=invalid)
    CloseVodDetail()
    RememberVodMetadataCache(season,{contentId:"season-a",simpleProgramList:[{contentId:"retired-write"}]})
    m.fixtureProviderConfig.kv = "A"
    snapshot=ReadVodMetadataCache(season)
    check_value("A resumes its own snapshot, stale key write rejected",true,snapshot<>invalid and snapshot.simpleProgramList[0].contentId="episode-a")
    m.fixtureProviderConfig = invalid
    check_value("Missing configuration cannot create or read metadata key",true,VodMetadataCacheKey("season",title,"season-a","0")=invalid and ReadVodMetadataCache(season)=invalid)
    check_value("Metadata key and cache exclude transient tokens",true,Instr(1,FormatJson(m.vodMetadataCache),"new-token")=0 and Instr(1,FormatJson(m.vodMetadataCache),"old-token")=0)
end sub

sub CheckDetailProvider()
    CloseVodDetail()
    m.testScope="v1:"+String(64,"a")
    m.fixtureProviderConfig={kv:"A"}
    m.fixtureProviderSession={portalCode:"provider",token:"A-token"}
    m.vodMetadataCache=invalid
    title={contentId:"same-provider-title",programType:"teleplay"}
    OpenVodDetail(title)
    first=m.vodDetailRequestOwner
    m.fixtureProviderSession.token="renewed"
    OpenVodDetail(title)
    check_value("Token renewal coalesces same provider detail",true,first.IsSameNode(m.vodDetailRequestOwner))
    m.fixtureProviderConfig.kv="B"
    OpenVodDetail(title)
    nextTask=m.vodDetailRequestOwner
    check_value("Same scope and title but different config starts successor",true,first.control="STOP" and not first.IsSameNode(nextTask))
    data={assetData:{contentId:"same-provider-title",sameSeasonSeriesList:[{contentId:"same-provider-title",seasonNumber:1},{contentId:"second-provider-season",seasonNumber:2}]}}
    OnVodDetailResp(Reply(first,data))
    check_value("First provider terminal cannot consume replacement",true,m.vodDetailRequestOwner<>invalid and m.vodDetailData=invalid)
    CloseVodDetail()
    m.vodMetadataCache=invalid
    OpenVodDetail(title)
    owner=m.vodDetailRequestOwner
    m.fixtureProviderConfig.kv="C"
    OnVodDetailResp(Reply(owner,data))
    check_value("Owned response after provider changes is not published",true,owner.control="STOP" and m.vodDetailRequestOwner=invalid and m.vodDetailData=invalid and not m.vodDetailLoading)
    CloseVodDetail()
    m.vodMetadataCache=invalid
    OpenVodDetail(title)
    owner=m.vodDetailRequestOwner
    count=m.requests.Count()
    m.fixtureProviderConfig.kv="D"
    OnVodDetailError(Reply(owner,invalid))
    check_value("Retired provider error cannot trigger a retry",true,owner.control="STOP" and m.vodDetailRequestOwner=invalid and m.requests.Count()=count)
    CloseVodDetail()
    OpenVodDetail(title)
    if m.vodDetailRequestOwner<>invalid then OnVodDetailResp(Reply(m.vodDetailRequestOwner,data))
    m.vodDetailSeasonIdx=1
    EnterVodSeasonEpisodes()
    seasonTask=m.vodDetailRequestOwner
    m.fixtureProviderConfig.kv="E"
    OnVodDetailResp(Reply(seasonTask,{assetData:{contentId:"second-provider-season",simpleProgramList:[{contentId:"retired-episode"}]}}))
    admitted=false
    if m.vodDetailSeasons.Count()>1 then admitted=m.vodDetailSeasons[1].loaded=true
    check_value("Retired provider season cannot publish episodes",true,not admitted and m.vodSeasonRequest=invalid and m.vodDetailRequestOwner=invalid and seasonTask.control="STOP")
    CloseVodDetail()
    m.fixtureProviderConfig=invalid
    count=m.requests.Count()
    OpenVodDetail(title)
    check_value("Unavailable provider cannot start detail request",true,m.vodDetailRequestOwner=invalid and m.requests.Count()=count and not m.vodDetailLoading)
    CloseVodDetail()
    m.fixtureProviderConfig={kv:"F"}
    OpenVodDetail(title)
    retained=m.vodDetailRequestOwner
    CloseVodDetail()
    OnVodDetailError(Reply(retained,invalid))
    check_value("Explicit cancellation leaves late error inert",true,retained.control="STOP" and m.vodDetailRequestOwner=invalid and m.vodDetailMode="")
end sub


sub CheckSeasonIdentity()
    rows = [{contentId:"one",seasonNumber:"01"},{contentId:"two",seasonNumber:1},{contentId:"three",seasonNumber:"002"}]
    groups = BuildVodSeasonGroups(rows, EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-a",seasonNumber:1},{contentId:"season-b",seasonNumber:2}],"season-a",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Numeric aliases do not split embedded and remote seasons", true, groups.Count() = 2 and groups[0].seasonId = "season-a" and groups[0].episodes.Count() = 2 and groups[1].seasonId = "season-b" and groups[1].episodes.Count() = 1)
    rows = [{contentId:"first",seasonNumber:1,seriesContentId:"season-A"},{contentId:"second",seasonNumber:"01",seriesContentId:"season-a"}]
    groups = BuildVodSeasonGroups(rows,EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-A",seasonNumber:"01"},{contentId:"season-a",seasonNumber:1}],"season-A",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Distinct explicit season identities sharing a number stay separate", true, groups.Count() = 2 and groups[0].seasonId = "season-A" and groups[0].episodes[0].contentId = "first" and groups[1].seasonId = "season-a" and groups[1].episodes[0].contentId = "second")
    groups = BuildVodSeasonGroups([{contentId:"anonymous",seasonNumber:"1"}],EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-A",seasonNumber:"01"},{contentId:"season-a",seasonNumber:1}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Ambiguous label cannot attribute anonymous episode to either provider ID", true, groups[0].seasonId = invalid and groups.Count() = 3)
    groups = BuildVodSeasonGroups([{contentId:"same",seasonNumber:1,seriesContentId:"season-A"},{contentId:"same",seasonNumber:"01"},{contentId:"extra",seasonNumber:1}],EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-A",seasonNumber:1}],"season-A",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Explicit owner and unique numeric aliases combine without duplicating child identity", true, groups.Count() = 1 and groups[0].seasonId = "season-A" and groups[0].episodes.Count() = 2)
    rows = [{contentId:"first",seasonNumber:1,seriesContentId:"root"},{contentId:"second",seasonNumber:2,seriesContentId:"root"}]
    groups = BuildVodSeasonGroups(rows,EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-a",seasonNumber:1},{contentId:"season-b",seasonNumber:2}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Current series parent keeps numbered seasons separate with unique directory owners", true, groups.Count() = 2 and groups[0].key = "1" and groups[0].episodes.Count() = 1 and groups[0].seasonId = "season-a" and groups[1].key = "2" and groups[1].episodes.Count() = 1 and groups[1].seasonId = "season-b" and groups[1].episodes[0].seriesContentId = "root")
    groups = BuildVodSeasonGroups(rows,EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"root",seasonNumber:2}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Exact directory identity only attaches the compatible numbered group", true, groups.Count() = 2 and groups[0].seasonId = invalid and groups[1].seasonId = "root" and groups[1].episodes.Count() = 1 and groups[1].episodes[0].contentId = "second")
    groups = BuildVodSeasonGroups(rows,EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"root"}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Unnumbered directory entry cannot choose ambiguous numbered groups", true, groups.Count() = 3 and groups[0].seasonId = invalid and groups[1].seasonId = invalid and groups[2].seasonId = "root" and groups[2].episodes.Count() = 0)
    groups = BuildVodSeasonGroups([{contentId:"first",seasonNumber:1,seriesContentId:"root"}],EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"root",seasonNumber:2}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Contradictory directory number does not bind the existing group", true, groups.Count() = 2 and groups[0].seasonId = invalid and groups[1].seasonId = "root" and groups[1].episodes.Count() = 0)
    groups = BuildVodSeasonGroups(rows,EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-a",seasonNumber:1},{contentId:"season-b",seasonNumber:1}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Current series parent cannot choose between ambiguous directory numbers", true, groups.Count() = 4 and groups[0].seasonId = invalid and groups[1].seasonId = invalid)
    groups = BuildVodSeasonGroups(rows,EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"season-a",seasonNumber:1},{contentId:"season-b",seasonNumber:2}],"another-root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Foreign parent is not treated as the current series owner", true, groups.Count() = 4 and groups[0].seasonId = invalid and groups[1].seasonId = invalid)
    groups = BuildVodSeasonGroups([{contentId:"chapter",seasonNumber:1,seriesContentId:"root"}],EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"ambiguous",seasonNumber:1},{contentId:"ambiguous",seasonNumber:2},{contentId:"distinct",seasonNumber:3}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Conflicting numbers for one directory identity cannot attribute chapters", true, groups.Count() = 3 and groups[0].seasonId = invalid and groups[1].seasonId = "ambiguous" and groups[1].episodes.Count() = 0 and groups[2].seasonId = "distinct")
    m.vodDetailSeries = {contentId:"root"}
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = m.vodDetailSeries
    m.vodDetailMode = "series"
    m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = groups
    requestCount = m.requests.Count()
    EnterVodSeasonEpisodes()
    check_value("Unresolved group cannot enter episode focus or request",true,m.vodDetailRegion = "seasons" and m.requests.Count() = requestCount)
    OpenVodEpisodeDetail(groups[0].episodes[0])
    check_value("Unresolved group cannot open detail using the root fallback",true,m.vodDetailMode = "series" and m.vodDetailItem.contentId = "root")
    m.vodDetailMode = "series"
    m.vodDetailRegion = "seasons"
    groups = BuildVodSeasonGroups([{contentId:"owned",seasonNumber:3,seriesContentId:"distinct"}],EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[{contentId:"distinct",seasonNumber:3}],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    m.vodDetailSeasons = groups
    EnterVodSeasonEpisodes()
    OpenVodEpisodeDetail(groups[0].episodes[0])
    check_value("Resolved group keeps exact season parent in episode detail",true,m.vodDetailMode = "episode" and m.vodEpisodeParentId = "distinct")
    m.vodDetailMode = "series"
    m.vodDetailRegion = "seasons"
    groups = BuildVodSeasonGroups([{contentId:"legacy",seasonNumber:1}],EpisodeSeasonKey)
    MergeVodSeasonDirectory(groups,[],"root",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    m.vodDetailSeasons = groups
    EnterVodSeasonEpisodes()
    OpenVodEpisodeDetail(groups[0].episodes[0])
    check_value("Without directory legacy episode route remains available",true,m.vodDetailMode = "episode" and m.vodEpisodeParentId = "root")
end sub
