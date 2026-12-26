function same_watch(other as Object) as Boolean
    return Type(other) = "roAssociativeArray" and other.id = m.id
end function
function timer_node() as Object
    return m.node
end function
function SafeStr(value as Dynamic) as String
    return value.ToStr()
end function
sub RecoveryQueue(reason as String)
    m.reasons.Push(reason)
end sub
sub init()
    m.failures = 0
    m.player = {state:"buffering"}
    m.reasons = []
    m.recoveryGeneration = 12
    m.recoveryState = "PLAYING"
    owned = {id: "owned", kind: "buffering", generation: 12, control: "start", isSameNode: same_watch}
    m.watchTimer = owned
    RecoveryWatch("buffering", 20)
    check_value("Duplicate buffering does not stop the original timer", "start", owned.control)
    OnRecoveryWatch({GetRoSGNode: timer_node, node: owned})
    check_value("Original buffering deadline still queues recovery", 1, m.reasons.Count())
    if m.reasons.Count() > 0 then
        check_value("Original deadline has buffering reason", "timeout_buffering", m.reasons[0])
    else
        check_value("Original deadline has buffering reason", "timeout_buffering", "")
    end if

    replaced = {id: "retired", kind: "buffering", generation: 11, control: "start", isSameNode: same_watch}
    m.watchTimer = replaced
    prior = m.reasons.Count()
    RecoveryWatch("buffering", 20)
    check_value("A timer of an older generation is retired", "stop", replaced.control)
    OnRecoveryWatch({GetRoSGNode: timer_node, node: replaced})
    check_value("Retired generation cannot queue recovery", prior, m.reasons.Count())

    startup = {id: "startup", kind: "startup", generation: 12, control: "start", isSameNode: same_watch}
    m.watchTimer = startup
    RecoveryWatch("buffering", 20)
    check_value("A different class of watchdog may be replaced", "stop", startup.control)
    beforeNew = m.reasons.Count()
    signal = {GetRoSGNode:timer_node,node:m.watchTimer}
    OnRecoveryWatch(signal)
    check_value("Actually current timer queues its callback", beforeNew + 1, m.reasons.Count())
    OnRecoveryWatch(signal)
    check_value("Expired timer cannot queue a duplicate", beforeNew + 1, m.reasons.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
