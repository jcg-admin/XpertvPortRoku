function ObservedFallbackTimer() as Object
    return m.node
end function
function IsSameFallbackTimer(other as Object) as Boolean
    return m.key = other.key
end function
sub DetachFallbackTimerField(field as String)
    m.detached.Push(field)
    if m.scene.vodFallbackTimer = invalid then m.revoked = true
    m.scene.fireFallback({node:m, GetRoSGNode:ObservedFallbackTimer})
end sub
sub PlayVodUrl()
    m.starts += 1
end sub

sub Main()
    m.failures = 0
    m.starts = 0
    m.fireFallback = OnVodFallbackTimer
    ready = {key:"A",control:"start", IsSameNode:IsSameFallbackTimer,
        UnobserveField:DetachFallbackTimerField, detached:[], scene:m, revoked:false}
    m.vodFallbackTimer = ready
    queued = {node:ready, GetRoSGNode:ObservedFallbackTimer}
    OnVodFallbackTimer(queued)
    check_value("Consume the owner before detaching its fire observer", true, ready.revoked and ready.detached.Join(",") = "fire")
    check_value("The owned timer stops and launches exactly once", true, m.vodFallbackTimer = invalid and ready.control = "stop" and m.starts = 1)
    successor = {key:"B",IsSameNode:IsSameFallbackTimer}
    m.vodFallbackTimer = successor
    OnVodFallbackTimer(queued)
    check_value("A duplicate fire leaves the successor intact", true, m.starts = 1 and m.vodFallbackTimer.IsSameNode(successor))
    print "FAILURES=";m.failures
end sub
