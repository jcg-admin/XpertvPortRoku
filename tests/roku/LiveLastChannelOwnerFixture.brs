function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function LiveProviderId() as String
    return "fixture"
end function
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
    m.flushes++
    if m.refuseFlush
        m.refuseFlush = false
        return false
    end if
    return true
end function
function LiveRegistryDelete(key as String) as Boolean
    m.raw = ""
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
    m.registry = {raw:"",writes:0,refuse:false,flushes:0,refuseFlush:false,Exists:LiveRegistryExists,Read:LiveRegistryRead,Write:LiveRegistryWrite,Flush:LiveRegistryFlush,Delete:LiveRegistryDelete}
    m.lastSavedSignature = ""
    m.lastLivePersistenceSuspended = false
    m.pendingLiveSave = {scope:CurrentWatchScope(),provider:"fixture",categoryId:"7",channelId:"successor",channelCode:"successor-code",protected:false}
    m.catIdx = 1
    m.player.channelCode = "successor-code"
    m.player.requestGeneration = 3
    m.items = []
    m.livePreviewOwner={item:{channelCode:"successor-code"},scope:CurrentWatchScope(),generation:3,directSelection:false}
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
    check_value("Current embedded notice commits only the pending identity", true, m.registry.writes = 1 and ParseJson(m.registry.raw)[0].channelId = "successor" and m.pendingLiveSave = invalid)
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
    ArrangeLiveLast()
    m.player.stateGeneration = 3
    m.registry.refuseFlush = true
    record = m.pendingLiveSave
    OnPlayerState(Notice(m.player,"playing"))
    check_value("Failed flush leaves the signature unconfirmed", true, m.lastSavedSignature = "" and m.registry.flushes = 2 and m.registry.raw = "")
    m.pendingLiveSave = record
    m.registry.refuseFlush = false
    OnPlayerState(Notice(m.player,"playing"))
    check_value("A later confirmation retries after restoring absent key", true, m.registry.flushes = 3 and m.registry.writes = 2 and m.lastSavedSignature <> "")
    ArrangeLiveLast()
    m.player.state = "error"
    OnPlayerState(Notice(m.player,"error"))
    check_value("Retired embedded failure keeps current pending restore", true, m.pendingLiveSave <> invalid and m.switchingLive)
    if IncludeConfirmedHistory()
        ArrangeLiveLast()
        m.historyCalls = 0
        m.pendingLiveSave.historyItem = {channelCode:"successor-code",id:"successor",_historyColumnId:7,name:"Canal"}
        m.player.stateGeneration = 2
        OnPlayerState(Notice(m.player,"playing"))
        check_value("Retired owner cannot confirm a history row",0,m.historyCalls)
        m.player.stateGeneration = 3
        OnPlayerState(Notice(m.player,"playing"))
        check_value("Current playback confirms exact history row",true,m.historyCalls=1 and m.historyConfirmed=true and m.historyItem.channelCode="successor-code")
        OnPlayerState(Notice(m.player,"playing"))
        check_value("Repeated playback callback does not confirm a second row",1,m.historyCalls)
    end if
    if IncludeDirectLiveOwner()
        CheckDirectLiveOwner()
        ArrangeLiveLast()
        m.player.stateGeneration=3
        m.livePreviewOwner.item.channelCode="retired-code"
        OnPlayerState(Notice(m.player,"playing"))
        check_value("Live catalog confirmation cannot persist an old ticket",true,m.registry.writes=0 and m.pendingLiveSave<>invalid)
        ArrangeDirectLive("home","error")
        m.player.requestGeneration=2
        OnPlayerState(Notice(m.player,"error"))
        check_value("Direct Live with contradictory renderer generation cannot recover",true,m.lastRecovery="" and not m.vodDiagnostic and m.player.visible)
    end if
    print "FAILURES="; m.failures
end sub

sub HistoryAdd(item as Object, kind as String, confirmed=false as Boolean)
    if kind <> "live" then return
    m.historyCalls++
    m.historyConfirmed=confirmed
    m.historyItem=item
end sub

function EmptyRetry(name as String) as Dynamic
    return invalid
end function
sub RecoveryQueue(reason as String)
    m.lastRecovery=reason
end sub
sub RecoveryWatch(kind as String,seconds as Integer)
    m.lastRecovery=kind
end sub
sub ClosePlayer()
    m.player.visible=false
end sub
sub ShowVodPlaybackError(formatError as Boolean, detail=invalid as Dynamic)
    m.vodDiagnostic=true
end sub
sub ArrangeDirectLive(section as String, state as String)
    ArrangeLiveLast()
    m.NAV=[{id:section}]
    m.player.channelCode="successor-code"
    m.player.requestGeneration=3
    m.items=[]
    m.player.CallFunc=EmptyRetry
    m.player.state=state
    m.player.stateGeneration=3
    m.liveFullscreen=true
    m.pendingLiveSave=invalid
    m.startupPlayback=false
    m.lastRecovery=""
    m.vodDiagnostic=false
    m.vodErrorActive=false
    m.recoveryWasPlaying=true
    m.livePreviewOwner={item:{channelCode:"successor-code"},scope:CurrentWatchScope(),generation:3,directSelection:true}
end sub
sub CheckDirectLiveOwner()
    ArrangeDirectLive("home","error")
    OnPlayerState(Notice(m.player,"error"))
    check_value("Home Live error enters only native Live recovery",true,m.lastRecovery="error" and not m.vodDiagnostic and m.player.visible)
    ArrangeDirectLive("history","nocodec")
    OnPlayerState(Notice(m.player,"nocodec"))
    check_value("History Live codec error avoids VOD diagnostic",true,m.lastRecovery="codec" and not m.vodDiagnostic)
    ArrangeDirectLive("home","buffering")
    OnPlayerState(Notice(m.player,"buffering"))
    check_value("Direct Live buffering uses Live watchdog", "buffering",m.lastRecovery)
    ArrangeDirectLive("home","error")
    m.player.stateGeneration=2
    OnPlayerState(Notice(m.player,"error"))
    check_value("Retired direct Live notice cannot fail current player",true,m.lastRecovery="" and not m.vodDiagnostic and m.player.visible)
    ArrangeDirectLive("history","error")
    m.livePreviewOwner.item.channelCode="foreign"
    OnPlayerState(Notice(m.player,"error"))
    check_value("Contradictory direct Living owner cannot mutate playback",true,m.lastRecovery="" and not m.vodDiagnostic and m.player.visible)
end sub
