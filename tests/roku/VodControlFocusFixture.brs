function FindControlNode(id as String) as Object
    return m.nodes[id]
end function
sub ShowOSD()
    m.osd.visible = true
    m.shows++
end sub
sub RenderPlayerMenu()
    m.menus++
    m.menuRows = BuildPlayerMenuRows()
end sub
function BuildPlayerMenuRows() as Object
    rows = [{id:"playpause"},{id:"quality",hasSub:true},{id:"audio",hasSub:true},{id:"subs",hasSub:true}]
    if m.top.episodeNavigation <> invalid
        ep = m.top.episodeNavigation
        if ep.nextId <> invalid then rows.Push({id:"nextEpisode",episode:{epoch:ep.epoch,contentId:ep.contentId,seriesId:ep.seriesId,targetId:ep.nextId,targetSeriesId:ep.nextSeriesId,direction:"next"}})
        if ep.previousId <> invalid then rows.Push({id:"previousEpisode",episode:{epoch:ep.epoch,contentId:ep.contentId,seriesId:ep.seriesId,targetId:ep.previousId,targetSeriesId:ep.previousSeriesId,direction:"previous"}})
    end if
    return rows
end function
function GetSubListForMode(mode as String) as Object
    m.openedRow = mode
    return [{label:"Requested",active:false},{label:"Effective",active:true}]
end function
sub SetPlaybackUiState(state as String)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(condition as Boolean, yes as String,no as String) as String
    if condition then return yes
    return no
end function
function TimerEventNode() as Object
    return m.node
end function
function TimerSame(node as Object) as Boolean
    return m.id = node.id
end function
sub RetireTestObserver(field as String)
    m.unobserved = field
end sub
sub Main()
    m.failures = 0
    m.shows = 0
    m.menus = 0
    m.top = {displayMode:"fullscreen", transport:"", FindNode:FindControlNode, nodes:{}}
    m.top.nodes = {vodControlHighlight:{visible:false}, vodSeekBackHint:{translation:[440,875],width:400,height:36},vodPlayPauseHint:{translation:[948,875],width:216,height:36},vodPlayRing:{translation:[892,870],width:50,height:50},vodSeekForwardHint:{translation:[1180,875],width:400,height:36},vodOptionsHint:{translation:[800,936],width:320,height:40},vodOptionsIcon:{translation:[816,940],width:32,height:32}}
    for each item in [{id:"vodPreviousEpisode",x:250,y:875,w:230},{id:"vodNextEpisode",x:1395,y:875,w:245},{id:"vodAudioHint",x:270,y:936,w:310},{id:"vodSubtitleHint",x:620,y:936,w:310},{id:"vodQualityHint",x:970,y:936,w:310}]
        m.top.nodes[item.id] = {translation:[item.x,item.y],width:item.w,height:36,visible:false}
    end for
    m.top.nodes.vodSeekBackHint.translation = [540,875]
    m.top.nodes.vodSeekBackHint.width = 230
    m.top.nodes.vodSeekBackIcon = {translation:[500,875],width:36,height:36}
    m.top.nodes.vodPlayPauseHint.translation = [860,875]
    m.top.nodes.vodPlayPauseHint.width = 200
    m.top.nodes.vodPlayRing.translation = [804,870]
    m.top.nodes.vodSeekForwardHint.translation = [1125,875]
    m.top.nodes.vodSeekForwardHint.width = 230
    m.top.nodes.vodSeekForwardIcon = {translation:[1085,875],width:36,height:36}
    m.top.nodes.vodOptionsHint.translation = [1320,936]
    m.top.nodes.vodOptionsHint.width = 310
    m.top.nodes.vodOptionsIcon.translation = [1330,940]
    m.video = {state:"playing",content:{}}
    m.osd = {visible:false}
    m.liveOsd = {visible:false}
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.menuOpen = false
    check_value("Ordinary left before focus preserves existing physical route", false, HandleVodControlKey("left"))
    check_value("First OK reveals rail without commanding playback or opening menu", true, HandleVodControlKey("OK") and m.top.nodes.vodControlHighlight.visible and m.top.transport = "" and m.menus = 0)
    HandleVodControlKey("back")
    check_value("Up reveals and focuses pause control", true, HandleVodControlKey("up") and m.top.nodes.vodControlHighlight.visible = true and m.top.nodes.vodControlHighlight.translation[0] = 800 and m.top.nodes.vodControlHighlight.frameWidth = 264 and m.top.nodes.vodControlHighlight.frameHeight = 58)
    check_value("OK publishes existing pause transport", true, HandleVodControlKey("OK") and m.top.transport = "playpause")
    check_value("Right moves focus without seeking", true, HandleVodControlKey("right") and m.top.transport = "playpause" and m.top.nodes.vodControlHighlight.translation[0] = 1081 and m.top.nodes.vodControlHighlight.frameWidth = 278)
    check_value("OK publishes existing forward transport", true, HandleVodControlKey("OK") and m.top.transport = "seekfwd")
    check_value("Left twice selects back", true, HandleVodControlKey("left") and HandleVodControlKey("left") and HandleVodControlKey("OK") and m.top.transport = "seekback")
    check_value("Physical play key is not consumed by focus", false, HandleVodControlKey("play"))
    check_value("Back releases rail and hides OSD before leaving video", true, HandleVodControlKey("back") and m.top.nodes.vodControlHighlight.visible = false and not m.osd.visible and not HandleVodControlKey("back"))
    m.osd.visible = true
    m.top.transport = "seekfwd"
    timer = {id:2, UnobserveField:RetireTestObserver, control:"start"}
    m.osdTimer = timer
    check_value("Unfocused visible OSD consumes Back without playback mutation", true, HandleVodControlKey("back") and not m.osd.visible and m.video.state = "playing" and m.top.transport = "seekfwd")
    check_value("Back retires only the OSD timer", true, m.osdTimer = invalid and timer.control = "stop" and timer.unobserved = "fire")
    check_value("After OSD dismissal the next Back remains available to owner", false, HandleVodControlKey("back"))
    m.menuOpen = true
    m.osd.visible = true
    check_value("An open menu retains Back ownership", true, not HandleVodControlKey("back") and m.osd.visible)
    m.menuOpen = false
    m.video.state = "paused"
    check_value("Paused OSD consumes Back without resuming", true, HandleVodControlKey("back") and not m.osd.visible and m.video.state = "paused")
    m.video.state = "playing"
    HandleVodControlKey("down")
    prior = m.top.transport
    check_value("Down from pause reaches Subtitles without transport",true,HandleVodControlKey("down") and m.vodControlIndex=6 and m.top.nodes.vodControlHighlight.translation[1]=932 and m.top.transport=prior)
    check_value("Up returns to pause without transport",true,HandleVodControlKey("up") and m.vodControlIndex=2 and m.top.transport=prior)
    HandleVodControlKey("right")
    check_value("Down from forward reaches Quality and Up restores forward",true,HandleVodControlKey("down") and m.vodControlIndex=7 and HandleVodControlKey("up") and m.vodControlIndex=3)
    HandleVodControlKey("down")
    HandleVodControlKey("right")
    check_value("Options selection opens current playback menu", true, HandleVodControlKey("OK") and m.menus = 1 and not m.top.nodes.vodControlHighlight.visible and m.menuOpen and m.top.menuOpen and m.menuMode="vod" and not m.osd.visible and m.top.transport=prior)
    check_value("An open options menu owns remote keys",false,HandleVodControlKey("down"))
    ClosePlayerMenu()
    HandleVodControlKey("up")
    timer = {id:1,IsSameNode:TimerSame,UnobserveField:RetireTestObserver}
    m.osdTimer = timer
    HideOSD({node:timer,GetRoSGNode:TimerEventNode})
    check_value("Inactivity retires rail focus", true, not m.top.nodes.vodControlHighlight.visible and not m.osd.visible)
    check_value("OK after inactivity reveals rail again without action", true, HandleVodControlKey("OK") and m.top.nodes.vodControlHighlight.visible and m.top.transport = "seekfwd" and m.menus = 1)
    m.video.state = "finished"
    check_value("Finished title cannot expose active rail", false, HandleVodControlKey("up"))
    m.video.state = "buffering"
    prior = m.top.transport
    m.osd.visible = false
    m.vodControlHighlight.visible = false
    check_value("Owned buffering Down reveals option-only focus",true,HandleVodControlKey("down") and m.vodControlIndex=8 and m.osd.visible and m.top.transport=prior)
    check_value("Buffering Options OK opens menu without transport",true,HandleVodControlKey("OK") and m.menuOpen and m.top.transport=prior)
    ClosePlayerMenu()
    m.video.state="playing"
    HandleVodControlKey("up")
    m.video.state="buffering"
    check_value("A stale transport focus on buffering never issues pause or seek",true,HandleVodControlKey("OK") and m.vodControlIndex=8 and not m.menuOpen and m.top.transport=prior)
    check_value("Buffering OSD Back hides only rail for owned Video",true,HandleVodControlKey("back") and not m.osd.visible and m.top.transport=prior)
    check_value("Buffering physical play key retains its dedicated route",false,HandleVodControlKey("play"))
    m.vodSourceInstalled=false
    check_value("Uninstalled source never exposes options rail",false,HandleVodControlKey("down"))
    m.vodSourceInstalled=true : m.vodPlaybackState="PLAYBACK_CANCELLED"
    check_value("Terminal logical owner cannot resurrect stale buffering controls",false,HandleVodControlKey("down"))
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video.state = "playing"
    m.top.vodContentId = "current"
    m.top.vodSeriesContentId = "season"
    m.top.episodeNavigation = {epoch:4,contentId:"current",seriesId:"season",nextId:"next",nextSeriesId:"season",previousId:"before",previousSeriesId:"season"}
    HandleVodControlKey("up")
    check_value("Verified episodic neighbors appear only for current content", true, m.top.nodes.vodPreviousEpisode.visible and m.top.nodes.vodNextEpisode.visible)
    beforeTransport = m.top.transport
    HandleVodControlKey("right")
    HandleVodControlKey("right")
    check_value("Navigating to next episode has no side effect", true, m.vodControlIndex=4 and m.top.episodeAction=invalid and m.top.transport=beforeTransport)
    m.top.episodeNavigation.nextId = "replacement"
    HandleVodControlKey("OK")
    check_value("Changed next identity cannot execute stale focus", true, m.top.episodeAction=invalid and not m.menuOpen)
    HandleVodControlKey("OK")
    check_value("Explicit refreshed next enters existing episode route", true, m.top.episodeAction<>invalid and m.top.episodeAction.targetId="replacement" and m.top.episodeAction.direction="next")
    HandleVodControlKey("up")
    HandleVodControlKey("left")
    HandleVodControlKey("left")
    HandleVodControlKey("OK")
    check_value("Previous uses the same admitted episode action", true, m.top.episodeAction.targetId="before" and m.top.episodeAction.direction="previous")
    m.top.episodeNavigation.contentId = "other"
    HandleVodControlKey("up")
    check_value("Foreign episode envelope hides both episode controls", true, not m.top.nodes.vodPreviousEpisode.visible and not m.top.nodes.vodNextEpisode.visible)
    HandleVodControlKey("down")
    HandleVodControlKey("left")
    HandleVodControlKey("OK")
    check_value("Audio shortcut opens its existing submenu without selecting a track", true, m.openedRow="audio" and m.menuOpen and m.menuSubCursor=1)
    ClosePlayerMenu()
    HandleVodControlKey("up")
    HandleVodControlKey("down")
    HandleVodControlKey("OK")
    check_value("Subtitle shortcut opens its existing submenu", true, m.openedRow="subs" and m.menuOpen and m.menuSubCursor=1)
    ClosePlayerMenu()
    HandleVodControlKey("up")
    HandleVodControlKey("right")
    HandleVodControlKey("down")
    HandleVodControlKey("OK")
    check_value("Quality shortcut opens its existing submenu", true, m.openedRow="quality" and m.menuOpen and m.menuSubCursor=1)
    ClosePlayerMenu()
    m.top.episodeNavigation.contentId = "current"
    m.top.episodeNavigation.nextPending = true
    HandleVodControlKey("up")
    check_value("Unresolved season edge never presents a verified next episode", true, not m.top.nodes.vodNextEpisode.visible)
    m.top.episodeNavigation.nextPending = false
    HandleVodControlKey("right")
    HandleVodControlKey("right")
    m.top.episodeNavigation.nextId = ""
    lastAction = m.top.episodeAction
    HandleVodControlKey("OK")
    check_value("Disappearing focused episode cannot become a transport command", true, FormatJson(m.top.episodeAction)=FormatJson(lastAction) and m.vodControlIndex=2 and m.top.transport=beforeTransport)
    m.top.episodeNavigation.nextId = "current"
    m.top.episodeNavigation.nextSeriesId = "following-season"
    HandleVodControlKey("right")
    HandleVodControlKey("right")
    check_value("Verified same child ID in another season keeps next control", true, m.top.nodes.vodNextEpisode.visible and m.vodControlIndex=4)
    HandleVodControlKey("OK")
    check_value("Cross-season next publishes exact distinct parent without restart prompt", true, m.top.episodeAction.targetId="current" and m.top.episodeAction.targetSeriesId="following-season" and not m.menuOpen)
    m.top.episodeNavigation.nextSeriesId = "season"
    HandleVodControlKey("up")
    check_value("Identical child and parent never appears as next", false, m.top.nodes.vodNextEpisode.visible)
    print "FAILURES=";m.failures
end sub
