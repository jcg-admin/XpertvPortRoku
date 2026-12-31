function IsCatAdult(cat as Object) as Boolean
    return cat.adult = true
end function

function ReadTimer() as Object
    return m.timer
end function

function SameTimer(other as Object) as Boolean
    return m.identity = other.identity
end function

sub PlayLiveItem(idx as Integer, fullscreen as Boolean)
    m.opened.Push({ idx: idx, fullscreen: fullscreen, internal: m.recoveryInternal })
end sub

sub Main()
    m.failures = 0
    m.opened = []
    m.items = [{id: "original", channelCode: "a"}, {id: "locked", channelCode: "b", isLock: true}, {id: "tried", channelCode: "c"}, {id: "next", channelCode: "d"}]
    m.categories = [{name: "General"}]
    m.catIdx = 0
    m.adultUnlocked = false
    m.gridIdx = 0
    m.recoveryTried = {original: true, tried: true}
    m.recoveryWasPlaying = true
    m.recoveryRetryUsed = false
    m.recoveryGeneration = 7
    m.recoveryState = "RECOVERING"
    m.player = {control: "play", statusMessage: "",visible:true,requestGeneration:7,channelCode:"a"}
    m.livePreviewOwner = {item:m.items[0],scope:CurrentWatchScope(),generation:7,protected:false,directSelection:false}
    m.recoveryTimer = {identity: "owner", generation: 7, isSameNode: SameTimer}
    OnRecoveryTransition({GetRoSGNode: ReadTimer, timer: {identity: "retired", generation: 7, isSameNode: SameTimer}})
    check_value("Unowned timer cannot reopen playback", 0, m.opened.Count())
    event = {GetRoSGNode: ReadTimer, timer: m.recoveryTimer}
    m.recoveryTimer.generation = 6
    OnRecoveryTransition(event)
    check_value("Owned timer from an older generation cannot reopen playback", 0, m.opened.Count())
    m.recoveryTimer.generation = 7
    OnRecoveryTransition(event)
    check_value("Current timer retries original exactly once", true, m.opened.Count() = 1 and m.opened[0].idx = 0 and m.recoveryRetryUsed)
    check_value("Retry is fullscreen and internal only during opening", true, m.opened[0].fullscreen and m.opened[0].internal and not m.recoveryInternal)
    OnRecoveryTransition(event)
    check_value("Next transition skips tried and locked entries", true, m.opened.Count() = 2 and m.opened[1].idx = 3 and not m.recoveryRetryUsed)
    m.recoveryWasPlaying = false
    m.recoveryTried.next = true
    OnRecoveryTransition(event)
    check_value("Exhaustion performs no more opens", 2, m.opened.Count())
    check_value("Exhaustion stops player and exposes LIVE-003", true, m.recoveryState = "FAILED" and m.player.control = "stop" and Left(m.player.statusMessage, 8) = "LIVE-003")
    OnRecoveryTransition(event)
    check_value("Timer cannot reopen after failure", 2, m.opened.Count())
    if CheckRecoveryObserver() then VerifyRecoveryObserverFailure()
    if CheckDirectRecovery() then VerifyDirectRecovery()
    if CheckLiveDiagnostic() then VerifyLiveDiagnostic()
    if CheckRecoveryOwner() then VerifyRecoveryOwner()
    print "FAILURES="; m.failures.ToStr()
end sub

function FixtureAddRecoveryField(name as String, kind as String, alwaysNotify as Boolean) as Boolean
    return true
end function
function FixtureRejectRecoveryObservation(name as String, callback as String) as Boolean
    return false
end function
function MakeRejectedRecoveryTimer() as Object
    return {control:"init", AddField:FixtureAddRecoveryField, ObserveField:FixtureRejectRecoveryObservation}
end function
sub VerifyRecoveryObserverFailure()
    m.liveFullscreen = true
    m.player = {visible:true,control:"play",statusMessage:"",requestGeneration:m.recoveryGeneration,channelCode:"a"}
    m.livePreviewOwner = {item:m.items[0],scope:CurrentWatchScope(),generation:m.recoveryGeneration,protected:false,directSelection:false}
    m.recoveryState = "LOADING"
    m.watchTimer = invalid
    m.recoveryTimer = invalid
    RecoveryQueue("timeout_startup")
    check_value("A rejected recovery observer cannot leave a transition pending", true, m.recoveryState = "FAILED" and m.recoveryTimer = invalid)
    check_value("An unobservable transition stops instead of promising another channel", true, m.player.control = "stop" and Instr(1, m.player.statusMessage, "No se pudo reintentar") > 0)
end sub

function CurrentWatchScope() as Dynamic
    if m.scopeUnavailable = true then return invalid
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
sub VerifyDirectRecovery()
    m.opened=[]
    m.gridIdx=0
    m.items=[{id:"original",channelCode:"a"},{id:"successor",channelCode:"b"}]
    m.livePreviewOwner={directSelection:true,generation:7,scope:CurrentWatchScope(),item:m.items[0]}
    m.player={control:"play",statusMessage:"",visible:true,channelCode:"a",requestGeneration:7}
    m.liveFullscreen=true
    m.recoveryGeneration=7
    m.recoveryState="RECOVERING"
    m.recoveryWasPlaying=false
    m.recoveryRetryUsed=false
    m.recoveryTried={original:true}
    m.recoveryTimer={identity:"direct",generation:7,isSameNode:SameTimer}
    event={GetRoSGNode:ReadTimer,timer:m.recoveryTimer}
    OnRecoveryTransition(event)
    check_value("Direct channel retries same owner even before first playing",true,m.opened.Count()=1 and m.opened[0].idx=0 and m.recoveryRetryUsed)
    OnRecoveryTransition(event)
    check_value("Exhausted direct retry cannot tune neighboring history channel",true,m.opened.Count()=1 and m.recoveryState="FAILED" and m.player.control="stop")
    m.opened=[] : m.recoveryState="RECOVERING"
    m.recoveryTimer={identity:"next",generation:7,isSameNode:SameTimer}
    event.timer=m.recoveryTimer
    m.livePreviewOwner.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.recoveryRetryUsed=false
    OnRecoveryTransition(event)
    check_value("Retired scope cannot start any new direct playback",0,m.opened.Count())
end sub

sub VerifyLiveDiagnostic()
    m.recoveryState = "RECOVERING"
    m.recoveryGeneration = 11
    m.player = {visible:true,requestGeneration:11,channelCode:"a",control:"play",statusMessage:""}
    m.livePreviewOwner = {scope:CurrentWatchScope(),generation:11,item:{channelCode:"a"},protected:false}
    CompleteLiveRecoveryFailure("LIVE-003 · Canal no disponible")
    check_value("Owned terminal Live failure is available to Settings", "LIVE-003", GetRecentLiveDiagnostic())
    m.player.visible = false
    check_value("Closing player preserves prior observation", "LIVE-003", GetRecentLiveDiagnostic())
    m.recentLiveDiagnostic = invalid
    m.player.visible = true
    m.livePreviewOwner.generation = 10
    m.recoveryState = "RECOVERING"
    CompleteLiveRecoveryFailure("LIVE-003")
    check_value("Retired Live owner cannot produce observation", invalid, GetRecentLiveDiagnostic())
    m.livePreviewOwner.generation = 11
    m.livePreviewOwner.protected = true
    m.recoveryState = "RECOVERING"
    CompleteLiveRecoveryFailure("LIVE-003")
    check_value("Protected owner does not create diagnostic history", invalid, GetRecentLiveDiagnostic())
    m.recentLiveDiagnostic = {scope:"foreign",code:"LIVE-003"}
    check_value("Foreign scope cannot read previous Live error", invalid, GetRecentLiveDiagnostic())
end sub

sub VerifyRecoveryOwner()
    for each scenario in ["reordered","removed","duplicate","foreign-scope","retired-player","locked","no-storage-scope"]
        m.scopeUnavailable = scenario = "no-storage-scope"
        m.opened = []
        m.items = [{id:"other",channelCode:"b"},{id:"original",channelCode:"a"},{id:"next",channelCode:"c"}]
        m.gridIdx = 0
        m.player = {visible:true,requestGeneration:20,channelCode:"a",statusMessage:"",control:"play"}
        m.livePreviewOwner = {item:m.items[1],generation:20,scope:CurrentWatchScope(),protected:false,directSelection:false}
        m.recoveryGeneration = 20
        m.recoveryState = "RECOVERING"
        m.recoveryWasPlaying = true
        m.recoveryRetryUsed = false
        m.recoveryTried = {}
        m.watchTimer = invalid
        m.recoveryTimer = {identity:"owner-new",generation:20,control:"start",IsSameNode:SameTimer}
        if scenario = "removed" then m.items.Delete(1)
        if scenario = "duplicate" then m.items.Push({id:"original",channelCode:"a"})
        if scenario = "foreign-scope" then m.livePreviewOwner.scope = "foreign"
        if scenario = "retired-player" then m.player.requestGeneration = 21
        if scenario = "locked" then m.items[1].isLock = true
        OnRecoveryTransition({GetRoSGNode:ReadTimer,timer:m.recoveryTimer})
        if scenario = "reordered"
            check_value("Recovery retries playing channel after favorite order changes", true,m.opened.Count()=1 and m.opened[0].idx=1)
        else if scenario = "no-storage-scope"
            check_value("Native playback recovery does not depend on storage identity", true,m.opened.Count()=1 and m.opened[0].idx=1)
        else
            check_value("Recovery cannot tune a different channel: "+scenario, 0,m.opened.Count())
        end if
    end for
    m.scopeUnavailable = false
end sub
