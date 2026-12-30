function SameEpisodeNode(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub AddEpisodeField(name as String, kind as String, alwaysNotify as Boolean)
end sub
function ObserveEpisodeNode(field as String, callback as String) as Boolean
    m.observed = callback
    return m.denied <> true
end function
sub UnobserveEpisodeNode(field as String)
    m.observed = invalid
end sub
function EpisodeChild(kind as String) as Object
    m.serial++
    child = {visible:false}
    if kind = "BusySpinner"
        child.poster = {}
        m.spinner = child
    else if kind = "Label"
        m.label = child
    end if
    return child
end function
function EpisodeNode(identifier as String) as Object
    return {identifier:identifier,visible:true,serial:0,IsSameNode:SameEpisodeNode,AddField:AddEpisodeField,ObserveField:ObserveEpisodeNode,UnobserveField:UnobserveEpisodeNode,CreateChild:EpisodeChild}
end function
function EpisodeGroupChild(kind as String) as Object
    m.serial++
    child = EpisodeNode("node-" + m.serial.ToStr())
    child.kind = kind
    m.children.Push(child)
    return child
end function
function EpisodeGroupChildren(count as Integer,start as Integer) as Object
    return m.children
end function
sub RemoveEpisodeGroupChildren(nodes as Object)
    m.children = []
end sub
function EpisodeGroup() as Object
    return {identifier:"overlay",visible:true,children:[],serial:0,CreateChild:EpisodeGroupChild,GetChildren:EpisodeGroupChildren,RemoveChildren:RemoveEpisodeGroupChildren,IsSameNode:SameEpisodeNode,ObserveField:ObserveEpisodeNode,UnobserveField:UnobserveEpisodeNode}
end function
function FakeEpisodeTimer() as Dynamic
    if m.denyTimerAllocation = true then return invalid
    if m.timerSerial = invalid then m.timerSerial = 0
    m.timerSerial++
    timer = EpisodeNode("timer-" + m.timerSerial.ToStr())
    timer.denied = m.denyTimerObserver
    m.lastTimer = timer
    return timer
end function
function EpisodeNoticeNode() as Object
    return m.node
end function
function EpisodeNoticeValue() as Dynamic
    return m.value
end function
function EpisodeNotice(node as Object,value as Dynamic) as Object
    return {node:node,value:value,GetRoSGNode:EpisodeNoticeNode,GetData:EpisodeNoticeValue}
end function
sub EpisodeStatus(node as Object,state as String,callback as String)
    node.loadStatus = state
    notice = EpisodeNotice(node,state)
    if callback = "OnEpisodePosterLoadStatus"
        OnEpisodePosterLoadStatus(notice)
    else
        OnPosterLoadStatus(notice)
    end if
end sub
function EpisodeThumbNodes() as Object
    rows = []
    for each child in m.vodDetailOverlay.children
        if child.kind = "Poster" and child.width = 86 then rows.Push(child)
    end for
    return rows
end function
function ThemeFont(size as Integer,bold as Boolean) as String
    return ""
end function
function VodSynopsis(item as Object,data as Dynamic) as String
    return ""
end function
sub AddVodTechnicalTags(g as Object,item as Object,data as Dynamic,x as Integer,y as Integer)
end sub
function ReadVodWatchSnapshot() as Object
    return []
end function
function FindVodWatchPosition(records as Object,contentId as Dynamic,seriesId as Dynamic) as Dynamic
    return invalid
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
sub RenderVodDetailArtwork(g as Object,layout as Object)
end sub
sub RenderVodPlayableDetail(g as Object)
end sub
sub RenderVodMiniBackdrop(g as Object,rect as Object)
end sub
sub RenderVodErrorPanel(g as Object)
end sub
sub Main()
    m.failures = 0
    m.workingImageHosts = [] : m.workingImageHostSet = {} : m.deadImageHosts = {}
    m.vodDetailOverlay = EpisodeGroup()
    m.vodDetailSeries = {contentId:"series",name:"Series"} : m.vodDetailItem = m.vodDetailSeries
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSynopsisExpanded = false
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 1
    m.vodDetailSeasons = [{key:"1",seasonId:"season-a",episodes:[{contentId:"missing",name:"Missing"},{contentId:"active",name:"Active",posterUrl:"https://old.invalid/first.jpg"},{contentId:"other",name:"Other",posterUrl:"https://old.invalid/second.jpg"}]},{key:"2",seasonId:"season-b",episodes:[{contentId:"replacement",name:"Replacement",posterUrl:"https://new.invalid/art.jpg"}]}]
    RenderVodDetail()
    thumbs = EpisodeThumbNodes()
    missing = thumbs[0] : active = thumbs[1]
    check_value("Episode without art shows a static regional absence state", true, missing.label <> invalid and missing.label.visible and missing.label.text = "Sin imagen")
    check_value("Visible episode thumbs have their own shared bounded loading owner", true, m.episodeArtworkOwners <> invalid and m.episodeArtworkTimer <> invalid and active.spinner <> invalid and active.spinner.visible and active.observed = "OnEpisodePosterLoadStatus")
    oldCallback = active.observed
    m.vodDetailSeasonIdx = 1 : m.vodDetailEpisodeIdx = 0
    RenderVodDetail()
    check_value("Changing season retires old pending thumbnails before replacing rows", true, active.observed = invalid and active.uri = "" and not active.spinner.visible)
    EpisodeStatus(active,"ready",oldCallback)
    check_value("Queued thumbnail result from retired season cannot mark its host working", 0, m.workingImageHosts.Count())
    print "FAILURES=";m.failures
end sub
