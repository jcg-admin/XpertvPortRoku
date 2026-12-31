function FixtureTask(id as String) as Object
    return {id:id, control:"RUN", IsSameNode:SameTask, ObserveField:ObserveTask, UnobserveField:UnobserveTask}
end function
function SameTask(other as Object) as Boolean
    return m.id = other.id
end function
function ObserveTask(field as String, observer as String) as Boolean
    return m.deniedField <> field
end function
sub UnobserveTask(field as String)
    if m.removed = invalid then m.removed = []
    m.removed.Push(field)
end sub
function EventNode() as Object
    return m.source
end function
function EventData() as Dynamic
    return m.data
end function
function DetailEvent(task as Object, data as Dynamic) as Object
    return {source:task, data:data, GetRoSGNode:EventNode, GetData:EventData}
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parses += 1
    return data
end function
function Api_OpTask(op as String, args as Object) as Object
    m.retries += 1
    m.lastRequestArgs = args
    m.startedTask = FixtureTask("retry")
    m.startedTask.control = "INIT"
    m.startedTask.deniedField = m.deniedField
    return m.startedTask
end function
sub RenderVodDetail()
    m.errorDuringRender = m.vodErrorActive
    m.renders += 1
end sub
function FirstImageUrl(item as Object) as String
    return ""
end function
sub BuildVodSeasons(episodes as Object)
    m.capturedEpisodes = episodes
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
function Tern(c as Boolean, yes as String, no as String) as String
    if c then return yes
    return no
end function
sub ResetDetail()
    m.NAV = [{id:"movies"}] : m.navIdx = 0
    m.vodDetailRequestOwner = FixtureTask("current")
    m.vodDetailRequestOwner.CallFunc = FixtureDetailRequestCall
    m.vodDetailRequestOwner.ticket={contentId:"current",itemType:"1",scope:CurrentWatchScope(),catalogContext:CurrentPortalCatalogContext()}
    m.vodDetailData = {title:"current"}
    m.vodDetailItem = {contentId:"current"}
    m.vodDetailMode = "movie"
    m.vodDetailLoading = true
    m.vodDetailTypeFlipped = false
    m.vodDetailRetried = false
    m.vodDetailReqType = "1"
    m.parses = 0
    m.retries = 0
    m.renders = 0
    m.deniedField = ""
    m.startedTask = invalid
end sub
sub Main()
    m.failures = 0
    ResetDetail()
    retired = FixtureTask("prior")
    current = m.vodDetailRequestOwner
    OnVodDetailResp(DetailEvent(retired, {title:"prior"}))
    check_value("Retired result is not parsed", 0, m.parses)
    check_value("Retired result cannot repaint current title", "current", m.vodDetailData.title)
    check_value("Current title keeps loading", true, m.vodDetailLoading)
    OnVodDetailError(DetailEvent(retired, invalid))
    check_value("Retired error cannot retry or stop current task", true, m.retries = 0 and current.control = "RUN")
    ResetDetail()
    current = m.vodDetailRequestOwner
    OnVodDetailResp(DetailEvent(current, {title:"fresh"}))
    check_value("Current result renders the new title", "fresh", m.vodDetailData.title)
    check_value("Current result consumes the owner", true, m.vodDetailRequestOwner = invalid)
    OnVodDetailResp(DetailEvent(current, {title:"duplicate"}))
    check_value("Duplicate result cannot repaint title", "fresh", m.vodDetailData.title)
    ResetDetail()
    OnVodDetailError(DetailEvent(m.vodDetailRequestOwner, invalid))
    check_value("Current error preserves the existing retry", 1, m.retries)
    CheckSeriesResponseShape()
    if IncludeDetailErrorCase() then VerifyNewDetailDoesNotInheritError()
    CheckSearchSeriesDetailKind()
    CheckHistoryEpisodeContext()
    CheckEpisodeAdmission()
    if IncludeObserverCase() then CheckObserverFailureSettlesDetail()
    if IncludeAdmissionCase() then CheckDirectAdmission()
    print "FAILURES="; m.failures
end sub

sub ResetSeries()
    ResetDetail()
    m.vodDetailMode = "series"
    m.vodDetailSeries = {contentId:"synthetic-series"}
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.capturedEpisodes = []
end sub
sub CheckSeriesResponseShape()
    ResetSeries()
    mixed = {assetData:{title:"Series",simpleProgramList:[{contentId:"A"},17,{contentId:"B"}]}}
    OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner, mixed))
    check_value("A mixed episode list settles loading and consumes its task", true, not m.vodDetailLoading and m.vodDetailRequestOwner = invalid and m.renders = 1)
    check_value("Valid episodes retain order despite a malformed sibling", true, m.capturedEpisodes.Count() = 2 and m.capturedEpisodes[0].contentId = "A" and m.capturedEpisodes[1].contentId = "B")
    ResetSeries()
    broken = {assetData:{title:"Series",simpleProgramList:{unexpected:"not an array"}}}
    OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner, broken))
    check_value("Malformed episode container keeps series data but no episode rows", true, not m.vodDetailLoading and m.vodDetailRequestOwner = invalid and m.vodDetailData.title = "Series" and m.capturedEpisodes.Count() = 0)
    ResetSeries()
    OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner, {assetData:4}))
    check_value("Malformed nested series cannot replace the current detail with a scalar", true, not m.vodDetailLoading and m.vodDetailData.title = "current")
end sub

sub ProbeDetailItemCodec(item as Object, seriesMode as Boolean, seriesId as String)
end sub

sub VerifyNewDetailDoesNotInheritError()
    m.vodDetailRequestOwner = invalid
    m.vodErrorActive = true
    m.lastVodPlaybackItem = {contentId:"old"}
    m.content = {visible:true}
    m.rail = {visible:true}
    m.vodDetailOverlay = {visible:false}
    OpenVodDetail({contentId:"new", programType:"movie"})
    check_value("New detail cannot render the previous playback error", true, not m.errorDuringRender and not m.vodErrorActive)
    check_value("New detail opens the intended title", true, m.vodDetailItem.contentId = "new" and m.vodDetailMode = "movie")
end sub

sub StartVodPlayback(item as Object, seriesMode as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.played = {item:item, seriesMode:seriesMode, seriesId:seriesId}
end sub
sub CheckHistoryEpisodeContext()
    m.NAV = [{id:"history"},{id:"vod"}]
    m.navIdx = 0
    m.vodDetailMode = "movie"
    m.vodDetailItem = {contentId:"ep-2", _historySeriesMode:true, _historySeriesContentId:"series-1"}
    m.vodDetailOverlay = {visible:true}
    m.gridIdx = 2
    StartVodDetailPlayback()
    check_value("History reopens a saved episode with its original series", true, m.played.seriesMode and m.played.seriesId = "series-1" and m.played.item.contentId = "ep-2" and m.gridIdx = 2)
    m.navIdx = 1
    StartVodDetailPlayback()
    check_value("Regular movie details do not use history-only metadata", true, not m.played.seriesMode and m.played.seriesId = "")
end sub

sub CheckEpisodeAdmission()
    ResetSeries()
    mixed = {assetData:{title:"Synthetic series",simpleProgramList:[{name:"Missing"}, {contentId:"  "}, {contentId:{value:"nested"}}, {contentId:"first-ok"}, {contentId:false}, {contentId:37}]}}
    OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner, mixed))
    check_value("Only episodes with playable identity are shown in the season", true, m.capturedEpisodes.Count() = 2 and m.capturedEpisodes[0].contentId = "first-ok" and m.capturedEpisodes[1].contentId = 37)
    check_value("Dropping unusable rows does not leave the detail loading", true, m.vodDetailRequestOwner = invalid and not m.vodDetailLoading and m.renders = 1)
end sub

sub CheckObserverFailureSettlesDetail()
    for each entry in ["open", "error_retry", "type_retry"]
        for each deniedField in ["rawResp", "error"]
            ResetDetail()
            m.deniedField = deniedField
            if entry = "open"
                m.content = {visible:true}
                m.rail = {visible:true}
                m.vodDetailOverlay = {visible:false}
                OpenVodDetail({contentId:"synthetic", programType:"movie"})
                expectedRenders = 2
            else if entry = "error_retry"
                OnVodDetailError(DetailEvent(m.vodDetailRequestOwner, invalid))
                expectedRenders = 1
            else
                OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner, invalid))
                expectedRenders = 1
            end if
            check_value(entry + " settles after " + deniedField + " registration fails", true, not m.vodDetailLoading and m.renders = expectedRenders)
            check_value(entry + " retires task after " + deniedField + " registration fails", true, m.vodDetailRequestOwner = invalid and m.startedTask.control = "STOP")
            removed = m.startedTask.removed
            check_value(entry + " detaches callbacks after " + deniedField + " registration fails", true, removed <> invalid and removed.Count() = 2)
        end for
    end for
end sub

sub CheckSearchSeriesDetailKind()
    m.deniedField = "" : m.retries = 0
    OpenVodDetail({contentId:"same-id", title:"Series result", _searchResultKind:"seriesList"})
    check_value("Search series group without program type requests a series detail", true, m.vodDetailMode = "series" and m.vodDetailRegion = "seasons" and m.lastRequestArgs.itemType = "0" and m.lastRequestArgs.contentId = "same-id")
    OpenVodDetail({contentId:"same-id", title:"Movie result", _searchResultKind:"resourceList"})
    check_value("Homonymous resource result retains the movie route", true, m.vodDetailMode = "movie" and m.lastRequestArgs.itemType = "1")
    OpenVodDetail({contentId:"explicit-series", programType:"teleplay"})
    check_value("Explicit series program type is unchanged", true, m.vodDetailMode = "series" and m.lastRequestArgs.itemType = "0")
    OpenVodDetail({contentId:"explicit-movie", programType:"movie", _searchResultKind:"seriesList"})
    check_value("Search fallback never overrides an explicit program type", true, m.vodDetailMode = "movie" and m.lastRequestArgs.itemType = "1")
end sub

function CurrentWatchScope() as Dynamic
    return m.scope
end function


sub CloseVodDetail(restoreFocus = true as Boolean)
    m.vodDetailMode=""
    m.vodDetailOverlay.visible=false
    m.closed++
end sub
sub ShowUiNotice(value as String)
    m.notice=value
end sub
function IsVodSection(section as String) as Boolean
    return section="movies" or section="vod"
end function
function v4a10() as Boolean
    return true
end function
sub PinShowVerify()
    m.pinRequests++
end sub
sub PinShowCreate()
    m.pinRequests++
end sub
sub FixtureFocus(value as Boolean)
end sub

sub ResetAdmission()
    ResetDetail()
    m.vodDetailRequestOwner=invalid : m.vodDetailMode="" : m.vodDetailLoading=false
    m.vodDetailItem=invalid : m.vodDetailData=invalid
    m.content={visible:true} : m.rail={visible:true} : m.vodDetailOverlay={visible:false,RemoveChildren:FixtureRemoveChildren,GetChildren:FixtureGetChildren}
    m.top={SetFocus:FixtureFocus} : m.seriesMode=false
    m.adultUnlocked=false : m.adultPendingIdx=-1 : m.adultPendingCat=-1
    m.pinContext="" : m.pinRequests=0 : m.closed=0 : m.notice=""
    m.played=invalid : m.playRequests=0
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.vodMetadataCache=invalid : m.vodDetailPinGrant=invalid
end sub
sub CheckDirectAdmission()
    ResetAdmission()
    m.items=[{contentId:"unknown",name:"Unknown",restricted:"unknown"}]
    OpenItem(0)
    check_value("Malformed catalog selection never starts a detail task",true,m.retries=0 and m.vodDetailRequestOwner=invalid and not m.vodDetailOverlay.visible and m.pinRequests=0)
    ResetAdmission()
    OpenVodDetail({contentId:"unknown",name:"Unknown",isLock:"false"})
    check_value("Direct malformed detail entry does not bypass catalog guard",true,m.retries=0 and m.vodDetailRequestOwner=invalid and not m.vodDetailOverlay.visible)
    ResetAdmission()
    OpenVodDetail({contentId:"https://fixture.invalid/resource",name:"URL"})
    check_value("Malformed direct detail identity is rejected before transport",true,m.retries=0 and m.vodDetailRequestOwner=invalid)
    ResetAdmission()
    OpenVodDetail({contentId:"foreign",_homeContinueScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"})
    check_value("Foreign explicit continuation context cannot dispatch a detail",true,m.retries=0 and m.vodDetailRequestOwner=invalid)
    ResetAdmission()
    m.items=[{contentId:"locked",name:"Locked",restricted:"1"}]
    OpenItem(0)
    check_value("Known locked catalog row requires PIN before detail task",true,m.pinRequests=1 and m.retries=0 and m.adultPendingIdx=0)
    if m.adultPendingIdx=0 then UnlockAndOpenPending()
    check_value("Accepted PIN opens detail without starting playback",true,not m.adultUnlocked and m.vodDetailPinGrant<>invalid and m.retries=1 and m.vodDetailItem.contentId="locked" and m.played=invalid)
    if m.vodDetailRequestOwner<>invalid then OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner,{assetData:{contentId:"locked",restricted:"1",title:"Allowed"}}))
    check_value("Authorized known locked response retains normal detail",true,m.vodDetailData<>invalid and m.vodDetailData.title="Allowed")
    HandleVodDetailKey("back")
    check_value("Back retires title A authorization and returns to catalog",true,not m.adultUnlocked and not m.vodDetailOverlay.visible)
    m.items=[{contentId:"locked-B",name:"Locked B",restricted:"1"}]
    OpenItem(0)
    check_value("Title B after Back requires new PIN and no detail dispatch",true,m.pinRequests=2 and m.retries=1 and m.adultPendingIdx=0)
    ResetAdmission()
    m.adultUnlocked=true
    m.items=[{contentId:"category-A",name:"Category A",restricted:"1"}]
    OpenItem(0)
    if m.vodDetailRequestOwner<>invalid then OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner,{assetData:{title:"Category A",restricted:"1"}}))
    HandleVodDetailKey("back")
    m.items=[{contentId:"category-B",name:"Category B",restricted:"1"}]
    OpenItem(0)
    check_value("Existing category grant survives detail Back independent of title PIN",true,m.adultUnlocked and m.retries=2 and m.pinRequests=0)
    for each response in [{contentId:"unrelated",title:"Wrong identity"},{contentId:["bad"],title:"Malformed identity"},{contentId:"public",_historyScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"},{contentId:"public",_homeContinueScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}]
        ResetAdmission()
        OpenVodDetail({contentId:"public",name:"Public"})
        if m.vodDetailRequestOwner<>invalid then OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner,{assetData:response}))
        check_value("Explicit foreign or malformed response cannot remain playable",true,m.vodDetailData=invalid and not m.vodDetailOverlay.visible and m.vodDetailMode="")
    end for
    ResetAdmission()
    m.items=[{contentId:"first",name:"First",restricted:"1"}]
    OpenItem(0)
    m.items=[{contentId:"replacement",name:"Replacement",restricted:"1"}]
    if m.adultPendingIdx=0 then UnlockAndOpenPending()
    check_value("PIN acceptance cannot unlock replacement title",true,m.retries=0 and not m.adultUnlocked and m.played=invalid)
    ResetAdmission()
    OpenVodDetail({contentId:"public",name:"Public"})
    check_value("Ordinary missing restriction fields still dispatch",true,m.retries=1 and m.vodDetailRequestOwner<>invalid)
    PlayVodDetail()
    check_value("Play before owned detail response cannot start playback",0,m.playRequests)
    if m.vodDetailRequestOwner<>invalid then OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner,{assetData:{contentId:"public",restricted:"unknown",title:"Rejected"}}))
    check_value("Malformed owned response cannot render or stay playable",true,m.vodDetailData=invalid and not m.vodDetailOverlay.visible and m.vodDetailMode="" and not m.vodDetailLoading)
    ResetAdmission()
    OpenVodDetail({contentId:"public",name:"Public"})
    if m.vodDetailRequestOwner<>invalid then OnVodDetailResp(DetailEvent(m.vodDetailRequestOwner,{assetData:{contentId:"public",isLock:true,title:"Unapproved"}}))
    check_value("Newly revealed restriction cannot bypass existing PIN",true,m.vodDetailData=invalid and not m.vodDetailOverlay.visible and m.vodDetailMode="")
end sub


function Hardware_CodecFromMetadata(value as Object) as String
    return ""
end function
function Hardware_CodecSupported(info as Dynamic, codec as String) as Boolean
    return true
end function
function PcBridge_LoadHost() as String
    return ""
end function


function FixtureGetChildren(count as Integer, index as Integer) as Object
    return []
end function
sub FixtureRemoveChildren(children as Object)
end sub
sub RetireVodDetailPoster()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailProbe()
end sub

function v4a21() as Dynamic
    return {kv:"fixture"}
end function
function v4a21_activeKv() as String
    return "fixture"
end function
function v4a25() as Dynamic
    return invalid
end function
