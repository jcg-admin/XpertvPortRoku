function FixtureSamePlayer(other as Object) as Boolean
    return m.id = other.id
end function
function FixtureMenuData() as Dynamic
    return m.action
end function
function FixtureMenuInfo() as Dynamic
    return m.info
end function
function FixtureMenuSender() as Dynamic
    return m.sender
end function
function FixtureMenuEvent(sender as Dynamic, action as String, generation as Dynamic) as Object
    info = {}
    if generation <> invalid then info.menuActionGeneration = generation
    return {sender:sender,action:action,info:info,GetRoSGNode:FixtureMenuSender,GetData:FixtureMenuData,GetInfo:FixtureMenuInfo}
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(condition as Boolean, first as Dynamic, second as Dynamic) as Dynamic
    if condition then return first
    return second
end function
function IsLiveSection(section as String) as Boolean
    return section = "vivo"
end function
function IsLocked(row as Object) as Boolean
    return false
end function
function IsCatAdult(row as Object) as Boolean
    return false
end function
sub OpenFullLivePanel(expanded as Boolean)
    m.guides++
end sub
function ToggleFavItem(row as Object) as Boolean
    m.favorites++
    return true
end function
sub ShowFavToast(message as String)
end sub
sub ExitLiveFullscreen()
    m.exits++
    m.liveFullscreen = false
end sub
sub ClosePlayer()
    m.closes++
    m.player.visible = false
end sub
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ArrangeMenuOwner(live as Boolean)
    m.player = {id:"current",visible:true,menuActionGeneration:8,IsSameNode:FixtureSamePlayer}
    m.NAV = [{id:Tern(live,"vivo","vod")}]
    m.navIdx = 0
    m.liveFullscreen = live
    m.gridIdx = 0
    m.items = [{name:"Fixture"}]
    m.catIdx = 0
    m.categories = [{name:"Fixture"}]
    m.favoritesPersistenceSuspended = false
    m.closes=0 : m.exits=0 : m.guides=0 : m.favorites=0
end sub
sub Main()
    m.failures=0
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",8))
    check_value("Current VOD exit closes its owner",1,m.closes)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",8))
    check_value("Current Live exit retains Live navigation",true,m.exits=1 and m.closes=0)
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",7))
    check_value("Delayed VOD exit cannot close successor",0,m.closes)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",7))
    check_value("Delayed Live exit cannot leave successor fullscreen",0,m.exits)
    ArrangeMenuOwner(false)
    foreign = {id:"foreign",visible:true,menuActionGeneration:8,IsSameNode:FixtureSamePlayer}
    OnPlayerMenuAction(FixtureMenuEvent(foreign,"exitPlayer",8))
    check_value("Foreign node cannot close current owner",0,m.closes)
    OnPlayerMenuAction(FixtureMenuEvent(invalid,"exitPlayer",8))
    check_value("Missing sender cannot close current owner",0,m.closes)
    ArrangeMenuOwner(false)
    m.player.visible=false
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",8))
    check_value("Hidden owner cannot process exit",0,m.closes)
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",invalid))
    check_value("Missing generation cannot close current owner",0,m.closes)
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer","8"))
    check_value("Malformed generation cannot close current owner",0,m.closes)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"openGuide",8))
    check_value("Current Live guide still opens",1,m.guides)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"openGuide",7))
    check_value("Delayed guide cannot modify successor",0,m.guides)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Current favorite action still works",1,m.favorites)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",7))
    check_value("Delayed favorite action cannot mutate successor",0,m.favorites)
    ArrangeMenuOwner(true)
    m.favoritesPersistenceSuspended=true
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Existing persistence guard still rejects mutation",0,m.favorites)
    print "FAILURES=";m.failures
end sub
