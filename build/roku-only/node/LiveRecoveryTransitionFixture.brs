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
    m.player = {control: "play", statusMessage: ""}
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
    print "FAILURES="; m.failures.ToStr()
end sub
