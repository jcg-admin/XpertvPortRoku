function FindControlNode(id as String) as Object
    return m.nodes[id]
end function
sub ShowOSD()
    m.osd.visible = true
    m.shows++
end sub
sub RenderPlayerMenu()
    m.menus++
end sub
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
    m.video = {state:"playing",content:{}}
    m.osd = {visible:false}
    m.liveOsd = {visible:false}
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.menuOpen = false
    check_value("Ordinary left before focus preserves existing physical route", false, HandleVodControlKey("left"))
    check_value("First OK reveals rail without commanding playback or opening menu", true, HandleVodControlKey("OK") and m.top.nodes.vodControlHighlight.visible and m.top.transport = "" and m.menus = 0)
    HandleVodControlKey("back")
    check_value("Up reveals and focuses pause control", true, HandleVodControlKey("up") and m.top.nodes.vodControlHighlight.visible = true and m.top.nodes.vodControlHighlight.translation[0] = 888 and m.top.nodes.vodControlHighlight.frameWidth = 280 and m.top.nodes.vodControlHighlight.frameHeight = 58)
    check_value("OK publishes existing pause transport", true, HandleVodControlKey("OK") and m.top.transport = "playpause")
    check_value("Right moves focus without seeking", true, HandleVodControlKey("right") and m.top.transport = "playpause" and m.top.nodes.vodControlHighlight.translation[0] = 1176 and m.top.nodes.vodControlHighlight.frameWidth = 408)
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
    check_value("Down from pause reaches visible Options lower row",true,HandleVodControlKey("down") and m.vodControlIndex=3 and m.top.nodes.vodControlHighlight.translation[1]=932 and m.top.transport=prior)
    check_value("Up from Options returns to pause without transport",true,HandleVodControlKey("up") and m.vodControlIndex=1 and m.top.transport=prior)
    HandleVodControlKey("right")
    check_value("Down from forward reaches Options and Up restores forward",true,HandleVodControlKey("down") and m.vodControlIndex=3 and HandleVodControlKey("up") and m.vodControlIndex=2)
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
    check_value("Owned buffering Down reveals option-only focus",true,HandleVodControlKey("down") and m.vodControlIndex=3 and m.osd.visible and m.top.transport=prior)
    check_value("Buffering Options OK opens menu without transport",true,HandleVodControlKey("OK") and m.menuOpen and m.top.transport=prior)
    ClosePlayerMenu()
    m.video.state="playing"
    HandleVodControlKey("up")
    m.video.state="buffering"
    check_value("A stale transport focus on buffering never issues pause or seek",true,HandleVodControlKey("OK") and m.vodControlIndex=3 and not m.menuOpen and m.top.transport=prior)
    check_value("Buffering OSD Back hides only rail for owned Video",true,HandleVodControlKey("back") and not m.osd.visible and m.top.transport=prior)
    check_value("Buffering physical play key retains its dedicated route",false,HandleVodControlKey("play"))
    m.vodSourceInstalled=false
    check_value("Uninstalled source never exposes options rail",false,HandleVodControlKey("down"))
    m.vodSourceInstalled=true : m.vodPlaybackState="PLAYBACK_CANCELLED"
    check_value("Terminal logical owner cannot resurrect stale buffering controls",false,HandleVodControlKey("down"))
    print "FAILURES=";m.failures
end sub
