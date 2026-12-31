function SamePoster(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub AddPosterField(name as String, kind as String, alwaysNotify as Boolean)
end sub
function ObservePosterField(field as String, callback as String) as Boolean
    m.observed = callback
    return m.observeDenied <> true
end function
sub UnobservePosterField(field as String)
    m.observed = invalid
end sub
function PosterChild(kind as String) as Object
    m.childCount++
    node = {visible:false}
    if kind = "BusySpinner"
        node.poster = {}
        m.spinner = node
    else if kind = "Label"
        m.label = node
    end if
    return node
end function
function NewPoster(identifier as String) as Object
    return {identifier:identifier, childCount:0, spinner:{visible:false,control:"stop"},label:{visible:false,text:""}, IsSameNode:SamePoster, AddField:AddPosterField, ObserveField:ObservePosterField, UnobserveField:UnobservePosterField, CreateChild:PosterChild}
end function
function StatusSender() as Object
    return m.poster
end function
function StatusValue() as String
    return m.status
end function
function PosterStatus(poster as Object, status as String) as Object
    poster.loadStatus = status
    return {poster:poster, status:status, GetRoSGNode:StatusSender, GetData:StatusValue}
end function
sub Main()
    m.failures = 0
    m.workingImageHostSet = {}
    m.workingImageHosts = []
    m.deadImageHosts = {}
    m.vodDetailOverlay = {visible:true}
    placeholder = "pkg:/images/ui/poster_placeholder.png"
    catalog = "https://catalog.invalid/images/first.png"
    detail = "https://metadata.invalid/images/second.png"
    blank = NewPoster("blank")
    SetupVodDetailPoster(blank, {}, invalid, 400, 600)
    check_value("Missing detail art displays a no-cover label without a watcher", true, blank.uri = "" and blank.observed = invalid and blank.label <> invalid and blank.label.visible and blank.label.text = "Sin portada" and not blank.spinner.visible)
    active = NewPoster("active")
    SetupVodDetailPoster(active, {posterUrl:catalog}, {posterUrl:detail}, 260, 390)
    check_value("Known art loads first with one centered spinner", true, active.uri = catalog and active.spinner <> invalid and active.spinner.visible and active.spinner.control = "start" and active.spinner.translation[0] = 104 and active.spinner.translation[1] = 169 and not active.label.visible)
    OnPosterLoadStatus(PosterStatus(active, "failed"))
    check_value("Failed catalog art can use artwork from current detail metadata", detail, active.uri)
    check_value("An intermediate fallback keeps loading state", true, active.spinner.visible and active.spinner.control = "start")
    OnPosterLoadStatus(PosterStatus(active, "ready"))
    check_value("Loaded artwork stops and hides the spinner and placeholder", true, not active.spinner.visible and active.spinner.control = "stop" and not active.label.visible)
    check_value("Metadata artwork does not mark the catalog host dead", true, m.workingImageHostSet["metadata.invalid"] = true and not m.deadImageHosts.DoesExist("catalog.invalid"))
    exhausted = NewPoster("exhausted")
    SetupVodDetailPoster(exhausted, {posterUrl:catalog}, {posterUrl:detail}, 260, 390)
    OnPosterLoadStatus(PosterStatus(exhausted, "failed"))
    OnPosterLoadStatus(PosterStatus(exhausted, "failed"))
    OnPosterLoadStatus(PosterStatus(exhausted, "failed"))
    check_value("Exhausted detail fallbacks remain bounded with an explicit no-cover label", true, exhausted.retried and exhausted.label.visible and not exhausted.spinner.visible and exhausted.spinner.control = "stop")
    m.workingImageHostSet = {}
    m.workingImageHosts = []
    prior = NewPoster("prior")
    SetupVodDetailPoster(prior, {posterUrl:"https://retired.invalid/images/old.png"}, invalid, 400, 600)
    SetupVodDetailPoster(NewPoster("replacement"), {}, invalid, 400, 600)
    OnPosterLoadStatus(PosterStatus(prior, "ready"))
    check_value("Late status from a replaced poster cannot mark its host active", 0, m.workingImageHosts.Count())
    check_value("Replacing detail stops old spinner and detaches observer", true, not prior.spinner.visible and prior.spinner.control = "stop" and prior.observed = invalid)
    loading = NewPoster("closing")
    SetupVodDetailPoster(loading, {posterUrl:catalog}, invalid, 400, 600)
    RetireVodDetailPoster()
    check_value("Detail closure retires an active animation and observer", true, loading.spinner.control = "stop" and not loading.spinner.visible and loading.observed = invalid and m.vodDetailPoster = invalid)
    wide = NewPoster("wide")
    SetupVodDetailPoster(wide, {backdropUrl:catalog}, invalid, 400, 225)
    check_value("Wide artwork preserves aspect without a second owner", true, wide.loadDisplayMode = "scaleToFit" and m.vodDetailPoster.IsSameNode(wide) and wide.spinner.translation[0] = 174 and wide.spinner.translation[1] = 86)
    emptyWide = NewPoster("empty-wide")
    SetupVodDetailPoster(emptyWide, {}, invalid, 400, 225)
    check_value("Unavailable panoramic artwork has its own placeholder", true, emptyWide.uri = "" and emptyWide.label.visible and emptyWide.label.text = "Sin imagen panorámica" and not emptyWide.spinner.visible)
    tile = NewPoster("grid")
    SetupPoster(tile, {posterUrl:catalog}, 160, 240, "scaleToFill")
    if RequiresArtworkOwner()
        check_value("Unowned generic art starts neither a request nor animated children", true, tile.childCount = 0 and tile.uri <> catalog and tile.observed = invalid)
    else
        check_value("Grid art adds no animated children", true, tile.childCount = 0 and tile.uri = catalog)
    end if
    if IncludePanoramaFallback() then CheckPanoramaFallback()
    if IncludeArtworkReuse() then CheckDetailArtworkReuse()
    if IncludeArtworkDeadline() then CheckDetailArtworkDeadline()
    print "FAILURES="; m.failures
end sub

function CurrentWatchScope() as Dynamic
    return m.artworkScope
end function
function ThemeFont(size as Integer,bold as Boolean) as String
    return ""
end function
function THEME_BG() as String
    return "0x081321FF"
end function
function THEME_TEXT() as String
    return "0xFFFFFFFF"
end function
function THEME_MUTED() as String
    return "0xA4DEFFFF"
end function
sub RenderVodPlayableDetail(g as Object)
    if m.vodRetainedDetail = invalid then RenderVodDetailArtwork(g,ResolveVodDetailLayout(m.vodDetailItem,m.vodDetailData,false))
end sub
sub RenderVodSeriesDetail(g as Object)
    RenderVodDetailArtwork(g,ResolveVodDetailLayout(m.vodDetailSeries,m.vodDetailData,true))
end sub
sub RenderVodMiniBackdrop(g as Object,rect as Object)
end sub
sub RenderVodErrorPanel(g as Object)
end sub
function ArtworkGroupChild(kind as String) as Object
    m.serial++
    if kind = "Poster"
        node = NewPoster("child-" + m.serial.ToStr())
    else
        node = {}
    end if
    m.children.Push(node)
    return node
end function
function ArtworkGroupChildren(count as Integer,start as Integer) as Object
    return m.children
end function
sub ArtworkGroupRemove(nodes as Object)
    m.children = []
end sub
function ArtworkGroupAppend(node as Object) as Boolean
    if m.rejectAppend = true then return false
    m.children.Push(node)
    m.appends++
    return true
end function
function NewArtworkGroup() as Object
    return {children:[],serial:0,appends:0,visible:true,CreateChild:ArtworkGroupChild,GetChildren:ArtworkGroupChildren,RemoveChildren:ArtworkGroupRemove,AppendChild:ArtworkGroupAppend}
end function
sub CheckDetailArtworkReuse()
    m.artworkScope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.vodDetailOverlay = NewArtworkGroup()
    m.vodDetailMode = "movie"
    m.vodDetailItem = {contentId:"movie",posterUrl:"https://fixture.invalid/art.jpg"}
    m.vodDetailData = invalid
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSynopsisExpanded = false
    RenderVodDetail()
    first = m.vodDetailPoster
    RenderVodDetail()
    check_value("Repainting current detail retains the original loading poster owner", true, m.vodDetailPoster.IsSameNode(first) and first.observed = "OnPosterLoadStatus" and first.spinner.visible)
    OnPosterLoadStatus(PosterStatus(first,"ready"))
    RenderVodDetail()
    check_value("Ready poster retains its node and stopped spinner after repaint", true, m.vodDetailPoster.IsSameNode(first) and not first.spinner.visible and first.uri = "https://fixture.invalid/art.jpg")
    m.vodDetailItem.contentId = "other"
    RenderVodDetail()
    second = m.vodDetailPoster
    check_value("Same artwork URI in a different title cannot reuse old owner", true, not second.IsSameNode(first) and first.observed = invalid)
    m.artworkScope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    RenderVodDetail()
    third = m.vodDetailPoster
    check_value("Provider scope change retires prior pending poster", true, not third.IsSameNode(second) and second.observed = invalid and second.uri = "" and not second.spinner.visible)
    m.workingImageHosts = [] : m.workingImageHostSet = {}
    OnPosterLoadStatus(PosterStatus(second,"ready"))
    check_value("Stale previous scope callback cannot mark a host ready", 0, m.workingImageHosts.Count())
    m.vodDetailItem.contentVersion = "revision"
    RenderVodDetail()
    fourth = m.vodDetailPoster
    check_value("Content version change owns a fresh poster even for same URI", true, not fourth.IsSameNode(third) and third.observed = invalid)
    m.vodDetailItem.backdropUrl = "https://fixture.invalid/art.jpg"
    RenderVodDetail()
    fifth = m.vodDetailPoster
    check_value("New panoramic geometry creates correctly scaled native owner", true, not fifth.IsSameNode(fourth) and fifth.loadWidth = 400 and fifth.loadHeight = 225 and fifth.loadDisplayMode = "scaleToFit")
    m.vodDetailOverlay.rejectAppend = true
    RenderVodDetail()
    sixth = m.vodDetailPoster
    check_value("Failed native reattachment safely creates a fresh owned poster", true, not sixth.IsSameNode(fifth) and fifth.observed = invalid and fifth.uri = "")
    m.vodDetailOverlay.rejectAppend = false
    m.vodDetailItem = {contentId:"signed",posterUrl:"https://fixture.invalid/art.jpg?signature=fixture"}
    RenderVodDetail()
    signed = m.vodDetailPoster
    RenderVodDetail()
    check_value("Signed art follows ordinary loading and has no reuse key", true, not m.vodDetailPoster.IsSameNode(signed) and m.vodDetailPosterKey = invalid and signed.observed = invalid)
    m.vodDetailMode = "episode"
    m.vodDetailItem = {contentId:"same-child",posterUrl:"https://fixture.invalid/art.jpg"}
    m.vodDetailSeasons = [{seasonId:"season-a"},{seasonId:"season-b"}]
    m.vodDetailSeasonIdx = 0
    RenderVodDetail()
    episode = m.vodDetailPoster
    m.vodDetailSeasonIdx = 1
    RenderVodDetail()
    otherEpisode = m.vodDetailPoster
    check_value("Same child and URL in another season cannot reuse ownership", true, not otherEpisode.IsSameNode(episode) and episode.observed = invalid)
    OnPosterLoadStatus(PosterStatus(otherEpisode,"failed"))
    OnPosterLoadStatus(PosterStatus(otherEpisode,"failed"))
    RenderVodDetail()
    check_value("Exhausted safe artwork remains a terminal placeholder on repaint", true, m.vodDetailPoster.IsSameNode(otherEpisode) and otherEpisode.uri = "" and otherEpisode.label.visible and not otherEpisode.spinner.visible and otherEpisode.observed = invalid)
    RetireVodDetailPoster()
    RenderVodDetail()
    check_value("Explicit new detail lifecycle can request fresh artwork", true, not m.vodDetailPoster.IsSameNode(otherEpisode) and m.vodDetailPoster.spinner.visible)
    m.vodDetailItem = {contentId:"case",posterUrl:"https://fixture.invalid/Art.jpg",showPosterUrl:"https://fixture.invalid/art.jpg"}
    RenderVodDetail()
    check_value("Case-distinct URI paths survive fallback deduplication", true, m.vodDetailPoster.fallbackUrls.Count() = 2 and m.vodDetailPoster.fallbackUrls[0] <> m.vodDetailPoster.fallbackUrls[1])
    m.vodRetainedDetail = {phase:"paused",previewRect:[104,92,400,225]}
    retired = m.vodDetailPoster
    RenderVodDetail()
    check_value("Mini playback retires the prior artwork owner and reuse key", true, m.vodDetailPoster = invalid and m.vodDetailPosterKey = invalid and retired.uri = "" and retired.observed = invalid and not retired.spinner.visible)
end sub

sub CheckDetailArtworkDeadline()
    m.artworkScope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.vodDetailOverlay = NewArtworkGroup()
    m.vodDetailMode = "movie"
    m.vodDetailItem = {contentId:"movie",posterUrl:"https://fixture.invalid/art.jpg",showPosterUrl:"https://fixture.invalid/alt.jpg"}
    m.vodDetailData = invalid
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSynopsisExpanded = false
    RenderVodDetail()
    timer = m.vodDetailArtworkTimer
    check_value("Real detail rendering starts one bounded observed artwork deadline", true, timer <> invalid and timer.duration = 15 and timer.repeat = false and timer.control = "start" and timer.observed = "OnVodDetailArtworkDeadline")
    poster = m.vodDetailPoster
    OnPosterLoadStatus(PosterStatus(poster,"failed"))
    RenderVodDetail()
    check_value("Fallback and exact repaint preserve one deadline without restarting", true, m.vodDetailArtworkTimer.IsSameNode(timer) and m.vodDetailPoster.IsSameNode(poster) and poster.uri = "https://fixture.invalid/alt.jpg" and poster.spinner.visible)
    OnVodDetailArtworkDeadline(PosterStatus(timer,"fire"))
    check_value("Owned deadline makes a stalled poster static and detaches both observers", true, m.vodDetailArtworkTimer = invalid and timer.control = "stop" and timer.observed = invalid and poster.uri = "" and poster.observed = invalid and poster.label.visible and poster.label.text = "Portada no disponible" and not poster.spinner.visible)
    m.workingImageHosts = [] : m.workingImageHostSet = {}
    OnPosterLoadStatus(PosterStatus(poster,"ready"))
    RenderVodDetail()
    check_value("Late ready and repaint do not restart timed-out artwork or claim success", true, m.vodDetailPoster.IsSameNode(poster) and m.vodDetailArtworkTimer = invalid and poster.label.visible and m.workingImageHosts.Count() = 0)
    RetireVodDetailPoster()
    RenderVodDetail()
    nextTimer = m.vodDetailArtworkTimer
    nextPoster = m.vodDetailPoster
    check_value("Explicit reopen owns a fresh native deadline", true, not nextTimer.IsSameNode(timer) and not nextPoster.IsSameNode(poster) and nextPoster.spinner.visible)
    OnVodDetailArtworkDeadline(PosterStatus(timer,"fire"))
    check_value("Queued retired timer cannot expire the replacement poster", true, m.vodDetailArtworkTimer.IsSameNode(nextTimer) and nextPoster.spinner.visible and nextPoster.uri <> "")
    OnPosterLoadStatus(PosterStatus(nextPoster,"ready"))
    check_value("Ready retires deadline and observer without clearing displayed art", true, m.vodDetailArtworkTimer = invalid and nextTimer.control = "stop" and nextTimer.observed = invalid and nextPoster.observed = invalid and nextPoster.uri <> "" and not nextPoster.spinner.visible and not nextPoster.label.visible)
    OnVodDetailArtworkDeadline(PosterStatus(nextTimer,"fire"))
    OnPosterLoadStatus(PosterStatus(nextPoster,"failed"))
    check_value("Late failure or timer cannot revive loading after ready", true, m.vodDetailArtworkTimer = invalid and nextPoster.uri <> "" and not nextPoster.spinner.visible and not nextPoster.label.visible)
    m.vodDetailItem.contentId = "new-title"
    RenderVodDetail()
    replacement = m.vodDetailPoster
    replacementTimer = m.vodDetailArtworkTimer
    m.vodDetailItem.contentId = "replacement-title"
    RenderVodDetail()
    newest = m.vodDetailPoster
    newestTimer = m.vodDetailArtworkTimer
    OnVodDetailArtworkDeadline(PosterStatus(replacementTimer,"fire"))
    check_value("Changing title retires old pending deadline and preserves new owner", true, replacementTimer.control = "stop" and replacementTimer.observed = invalid and replacement.uri = "" and newestTimer.IsSameNode(m.vodDetailArtworkTimer) and newest.spinner.visible)
    RetireVodDetailPoster()
    check_value("Closure stops timer and animation and clears the pending URI", true, newestTimer.control = "stop" and newestTimer.observed = invalid and m.vodDetailArtworkTimer = invalid and newest.uri = "" and not newest.spinner.visible)
    m.detailTimerAllocationDenied = true
    m.vodDetailItem.contentId = "allocation"
    RenderVodDetail()
    denied = m.vodDetailPoster
    check_value("Timer allocation failure uses static unavailable art without issuing a URI", true, denied.uri = "" and denied.observed = invalid and m.vodDetailArtworkTimer = invalid and denied.label.text = "Portada no disponible" and denied.label.visible and not denied.spinner.visible)
    RenderVodDetail()
    check_value("Safe failed allocation placeholder is retained on ordinary repaint", true, m.vodDetailPoster.IsSameNode(denied) and m.vodDetailArtworkTimer = invalid)
    m.detailTimerAllocationDenied = false
    m.detailTimerObserveDenied = true
    m.vodDetailItem.contentId = "observe"
    RenderVodDetail()
    deniedObserve = m.vodDetailPoster
    check_value("Timer observer failure stops allocation and avoids an unwatched request", true, deniedObserve.uri = "" and deniedObserve.observed = invalid and m.vodDetailArtworkTimer = invalid and m.lastDetailTimer.control = "stop" and m.lastDetailTimer.observed = invalid and deniedObserve.label.visible and not deniedObserve.spinner.visible)
    m.detailTimerObserveDenied = false
    noWatcher = NewPoster("observer-denied")
    noWatcher.observeDenied = true
    last = m.lastDetailTimer
    SetupVodDetailPoster(noWatcher,{posterUrl:"https://fixture.invalid/art.jpg"},invalid,400,600)
    check_value("Poster observer failure shows static fallback and never starts timer", true, noWatcher.uri = "" and noWatcher.observed = invalid and noWatcher.label.visible and not noWatcher.spinner.visible and m.lastDetailTimer.IsSameNode(last) and m.vodDetailArtworkTimer = invalid)
    SetupVodDetailPoster(NewPoster("no-source"),{},invalid,400,600)
    check_value("Missing source remains distinct and allocates no deadline", true, m.vodDetailArtworkTimer = invalid and m.vodDetailPoster.label.text = "Sin portada" and m.vodDetailPoster.label.visible and not m.vodDetailPoster.spinner.visible)
end sub

function FakeDetailArtworkTimer() as Dynamic
    if m.detailTimerAllocationDenied = true then return invalid
    if m.detailTimerSerial = invalid then m.detailTimerSerial = 0
    m.detailTimerSerial++
    node = {identifier:"timer-" + m.detailTimerSerial.ToStr(),IsSameNode:SamePoster,ObserveField:ObservePosterField,UnobserveField:UnobservePosterField,control:"none"}
    node.observeDenied = m.detailTimerObserveDenied
    m.lastDetailTimer = node
    return node
end function


sub CheckPanoramaFallback()
    item = {contentId:"owned",backdropUrl:"https://fixture.invalid/wide.png",posterUrl:"https://fixture.invalid/portrait.png"}
    detail = {contentId:"foreign",posterUrl:"https://foreign.invalid/portrait.png"}
    layout = ResolveVodDetailLayout(item,detail,false)
    p = NewPoster("panorama-fallback")
    SetupVodDetailPoster(p,layout.item,layout.detail,layout.width,layout.height)
    check_value("Panorama remains first in the wide detail aperture", true, p.uri = item.backdropUrl and p.loadDisplayMode = "scaleToFit")
    OnPosterLoadStatus(PosterStatus(p,"failed"))
    check_value("Owned portrait is the next fallback when panorama fails", item.posterUrl,p.uri)
    check_value("Foreign art never enters the candidate list", true, p.fallbackUrls.Count() <= 2 and Instr(1,FormatJson(p.fallbackUrls),"foreign.invalid") = 0)
    OnPosterLoadStatus(PosterStatus(p,"ready"))
    check_value("Portrait fallback retires the spinner on success", true, not p.spinner.visible and not p.label.visible)
    RetireVodDetailPoster()
    layout = ResolveVodDetailLayout(item,{contentId:"owned",backdropUrl:"https://fixture.invalid/detail.png",posterUrl:"https://fixture.invalid/detail-portrait.png"},false)
    exhausted = NewPoster("panorama-exhausted")
    SetupVodDetailPoster(exhausted,layout.item,layout.detail,layout.width,layout.height)
    check_value("Both panoramic candidates precede portraits", true, exhausted.fallbackUrls.Count() = 4 and exhausted.fallbackUrls[0] = item.backdropUrl and exhausted.fallbackUrls[1] = "https://fixture.invalid/detail.png")
    for index = 0 to 4
        OnPosterLoadStatus(PosterStatus(exhausted,"failed"))
    end for
    check_value("Exhaustion retires the observer and shows the bounded error", true, exhausted.uri = "" and exhausted.observed = invalid and exhausted.label.visible and not exhausted.spinner.visible)
    item.posterList = []
    for index = 0 to 63
        item.posterList.Push({fileUrl:"https://fixture.invalid/extra" + index.ToStr() + ".png"})
    end for
    bounded = ResolveVodDetailLayout(item,detail,false)
    check_value("Fallback projection has an explicit sixteen-URL ceiling", 16,bounded.detail.posterList.Count())
    RetireVodDetailPoster()
end sub
