function TimerMatches(other as Object) as Boolean
    return m.id = other.id
end function
function TimerOf() as Object
    return m.src
end function
function WatchEvent() as Object
    return {src:m.watchTimer,GetRoSGNode:TimerOf}
end function
function SafeStr(value as Dynamic) as String
    return value.ToStr()
end function
sub RecoveryQueue(reason as String)
    m.reasons.Push(reason)
end sub
sub Main()
    m.failures = 0
    m.recoveryGeneration = 11
    m.recoveryState = "PLAYING"
    m.reasons = []
    m.player = {state:"paused"}
    m.watchTimer = {id:2,generation:11,kind:"buffering",control:"start",isSameNode:TimerMatches}
    OnRecoveryWatch(WatchEvent())
    check_value("Paused player cannot queue buffering recovery", 0, m.reasons.Count())
    m.reasons = []
    m.player.state = "stopped"
    m.watchTimer = {id:3,generation:11,kind:"buffering",control:"start",isSameNode:TimerMatches}
    OnRecoveryWatch(WatchEvent())
    check_value("Stopped player cannot queue buffering recovery", 0, m.reasons.Count())
    m.reasons = []
    m.player.state = "buffering"
    m.watchTimer = {id:4,generation:11,kind:"buffering",control:"start",isSameNode:TimerMatches}
    OnRecoveryWatch(WatchEvent())
    check_value("Live buffering still queues the existing decision", "timeout_buffering", m.reasons[0])
    m.reasons = []
    m.player.state = "stopped"
    m.recoveryState = "LOADING"
    m.watchTimer = {id:5,generation:11,kind:"startup",control:"start",isSameNode:TimerMatches}
    OnRecoveryWatch(WatchEvent())
    check_value("Startup without native play retains its watchdog", "timeout_startup", m.reasons[0])
    print "FAILURES="; m.failures.ToStr()
end sub
