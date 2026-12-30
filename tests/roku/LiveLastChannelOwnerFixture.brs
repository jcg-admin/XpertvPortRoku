function PlayerSame(other as Object) as Boolean
    return m.id = other.id
end function
function EventNode() as Object
    return m.player
end function
function EventState() as String
    return m.state
end function
function Notice(player as Object, state as String) as Object
    return {player:player, state:state, GetRoSGNode:EventNode, GetData:EventState}
end function
function FakeLiveRegistry() as Object
    return m.registry
end function
function LiveRegistryExists(key as String) as Boolean
    return m.raw <> ""
end function
function LiveRegistryRead(key as String) as String
    return m.raw
end function
function LiveRegistryWrite(key as String, raw as String) as Boolean
    m.writes++
    if m.refuse then return false
    m.raw = raw
    return true
end function
function LiveRegistryFlush() as Boolean
    return true
end function
sub ArrangeLiveLast()
    m.player = {id:"active",visible:true,state:"playing",stateGeneration:2,IsSameNode:PlayerSame}
    m.navIdx = 0
    m.NAV = [{id:"vivo"}]
    m.liveFullscreen = false
    m.recoveryGeneration = 3
    m.watchTimer = {control:"start"}
    m.recoveryState = "LOADING"
    m.switchingLive = true
    m.startupPlayback = true
    m.registry = {raw:"",writes:0,refuse:false,Exists:LiveRegistryExists,Read:LiveRegistryRead,Write:LiveRegistryWrite,Flush:LiveRegistryFlush}
    m.lastSavedSignature = ""
    m.pendingLiveSave = {provider:"fixture",categoryId:"7",channelId:"successor",protected:false}
    m.catIdx = 1
end sub
sub Main()
    m.failures = 0
    ArrangeLiveLast()
    timer = m.watchTimer
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Retired embedded notice cannot persist successor", true, m.registry.writes = 0 and m.pendingLiveSave <> invalid)
    check_value("Retired embedded notice cannot stop successor watchdog", true, timer.control = "start" and m.watchTimer <> invalid and m.startupPlayback)
    ArrangeLiveLast()
    m.player.stateGeneration = 3
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Current embedded notice commits only the pending identity", true, m.registry.writes = 1 and ParseJson(m.registry.raw).channelId = "successor" and m.pendingLiveSave = invalid)
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Repeated confirmation cannot write twice", 1, m.registry.writes)
    ArrangeLiveLast()
    m.player.stateGeneration = 3
    m.registry.refuse = true
    record = m.pendingLiveSave
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Failed registry write does not claim persistence", "", m.lastSavedSignature)
    m.pendingLiveSave = record
    m.registry.refuse = false
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Later confirmed channel retries failed persistence", true, m.registry.writes = 2 and m.registry.raw <> "")
    ArrangeLiveLast()
    m.player.stateGeneration = 3
    m.pendingLiveSave.protected = true
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Protected channel never enters persistent last channel", 0, m.registry.writes)
    print "FAILURES="; m.failures
end sub
