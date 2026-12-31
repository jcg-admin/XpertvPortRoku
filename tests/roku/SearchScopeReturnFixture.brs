function CurrentWatchScope() as String
    return m.scope
end function
function SameTask(other as Object) as Boolean
    return m.key = other.key
end function
function EventNode() as Object
    return m.node
end function
sub Unobserve(field as String)
    m.detached++
end sub
function PlayerReturnCall(name as String,title as String,series as String) as Dynamic
    m.commitCount++
    return true
end function
sub SetFocus(value as Boolean)
    m.focus = value
end sub
function ChildrenStub(count as Integer,start as Integer) as Object
    return []
end function
sub RemoveChildrenStub(children as Object)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function IsCatAdult(category as Object) as Boolean
    return false
end function
sub RecoveryCancel()
    m.cancelCount++
end sub
sub RenderGrid()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderVodDetail()
end sub
sub RetireVodRetainedPauseTimer()
    m.vodRetainedPauseTimer = invalid
end sub
sub RetireRetainedEpisodeList()
    m.vodRetainedEpisodeList = invalid
end sub
sub RetireHomeVodNearEndNotice()
    m.vodNearEndPanel = invalid
end sub
sub RetireVodEpisodeSeasonRequest()
    m.vodEpisodeSeasonRequest = invalid
end sub
sub RetireVodDetailWarning()
    m.vodDetailWarning = invalid
    m.vodNextEpisodeChoice = invalid
    m.vodResumeChoice = invalid
end sub
sub RetireCodecWarning()
    m.codecWarningDlg = invalid
end sub
sub RetirePinContext()
    m.pinVodDetailOwner = invalid
    m.vodDetailPinGrant = invalid
    m.adultUnlocked = false
end sub
sub RetireVodDetailTask()
    m.vodDetailRequestOwner = invalid
end sub
sub RetireVodDetailProbe()
    m.detailProbeTask = invalid
end sub
sub RetireEpisodePosterArtwork()
    m.episodeArtworkOwners = invalid
end sub
sub RetireVodDetailPoster()
end sub
sub LoadHomeContinueShelf()
end sub

sub ArrangeSearchReturn()
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.NAV = [{id:"search"}] : m.navIdx = 0 : m.region = "grid" : m.gridState = "ready"
    m.items = [{contentId:"movie",_searchResultKind:"resourceList"}] : m.rawItems = m.items
    m.gridIdx = 0 : m.rowOffset = 0
    m.searchViewScopeBound = true : m.searchViewScope = m.scope : m.searchQuery = "owned query"
    m.searchViewCatalogContext = CurrentPortalCatalogContext()
    m.searchTask = {key:"owned",IsSameNode:SameTask,UnobserveField:Unobserve,control:"RUN",detached:0}
    m.searchSnapshot = {scope:m.scope}
    m.searchPage = 1 : m.searchPendingPage = 2
    m.player = {visible:true,control:"play",vodContentId:"movie",vodSeriesContentId:"",CallFunc:PlayerReturnCall,commitCount:0}
    m.player.episodeNavigation = {nextId:"later"}
    m.lastVodPlaybackItem = {contentId:"movie"}
    m.lastVodPlaybackSeriesMode = false
    m.vodPlaybackScope = m.scope
    m.vodDetailMode = "movie" : m.vodDetailItem = m.lastVodPlaybackItem
    m.vodDetailData = {contentId:"movie"} : m.vodDetailSeries = {contentId:"legacy"}
    m.vodDetailSeriesData = {} : m.vodDetailSeasons = [{}]
    m.vodDetailLoading = true : m.vodRetrySnapshot = {position:15} : m.vodErrorActive = true
    m.vodDetailRequestOwner = {} : m.detailProbeTask = {} : m.vodDetailPinGrant = {}
    m.vodRetainedDetail = invalid : m.vodRetainedPauseTimer = invalid : m.vodRetainedEpisodeList = invalid
    m.vodDetailOverlay = {visible:false,GetChildren:ChildrenStub,RemoveChildren:RemoveChildrenStub}
    m.content = {visible:false} : m.rail = {visible:false} : m.liveCatOverlay = {}
    m.top = {visible:true,SetFocus:SetFocus} : m.categories = [] : m.catIdx = 0
    m.closingPlayer = false : m.cancelCount = 0
end sub
sub ReplaceSearchScope()
    m.scope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
end sub
sub Main()
    m.failures = 0
    ArrangeSearchReturn()
    task = m.searchTask
    ReplaceSearchScope()
    handled = HandleRemoteKey("back")
    check_value("Scope mismatch consumes key and retires search task", true, handled and task.control = "STOP" and m.searchTask = invalid)
    check_value("Visible old player is stopped and hidden", true, m.player.control = "stop" and not m.player.visible)
    check_value("Search return closes retired detail and restores empty focused grid", true, m.vodDetailMode = "" and not m.vodDetailOverlay.visible and m.top.focus = true and m.content.visible and m.rail.visible and m.items.Count()=0)
    check_value("Search retires prior detail and pending retry instead of retaining private metadata", true, m.vodDetailItem = invalid and m.vodDetailData = invalid and m.vodDetailSeries = invalid and m.vodRetrySnapshot = invalid and m.vodErrorActive=false)
    check_value("Search disables old playback ownership and navigation", true, m.vodPlaybackScope = invalid and m.lastVodPlaybackItem = invalid and m.player.episodeNavigation.Count() = 0)
    check_value("Search retires provider detail/probe and title permission", true, m.vodDetailRequestOwner = invalid and m.detailProbeTask = invalid and m.vodDetailPinGrant = invalid)
    check_value("No progress can be written to replacement namespace", 0,m.player.commitCount)
    ArrangeSearchReturn()
    m.player.visible = false : m.player.control = "pause"
    m.vodDetailOverlay.visible = true
    m.vodRetainedDetail = {phase:"paused",contentId:"movie"}
    m.vodRetainedPauseTimer = {}
    m.vodRetainedEpisodeList = {}
    task = m.searchTask
    ReplaceSearchScope()
    taken = TakeOwnedSearchTask({node:task,GetRoSGNode:EventNode})
    check_value("Old provider response cannot return ownership", false,taken)
    check_value("Hidden retained renderer is stopped", "stop",m.player.control)
    check_value("Hidden retained lease/timer/episode list are retired",true,m.vodRetainedDetail=invalid and m.vodRetainedPauseTimer=invalid and m.vodRetainedEpisodeList=invalid)
    check_value("Hidden return restores focused empty grid",true,m.top.focus=true and m.content.visible and not m.vodDetailOverlay.visible and m.vodDetailMode="")
    check_value("Retired playback cancellation occurs once",1,m.cancelCount)
    check_value("No stale episode progress is committed",0,m.player.commitCount)
    ArrangeSearchReturn()
    m.player.visible = false : m.vodDetailOverlay.visible = true
    ReplaceSearchScope()
    ClearRetiredSearchView()
    check_value("Detail-only origin is closed",true,m.vodDetailMode="" and not m.vodDetailOverlay.visible)
    check_value("Detail-only origin restores grid focus",true,m.top.focus=true and m.rail.visible and m.content.visible)
    ArrangeSearchReturn()
    ClearRetiredSearchView()
    check_value("Same scope explicit reset does not stop playback or close detail",true,m.player.visible and m.player.control="play" and m.vodDetailMode="movie")
    print "FAILURES=";m.failures.ToStr()
end sub
