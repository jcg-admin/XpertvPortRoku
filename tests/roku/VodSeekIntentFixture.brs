function SameSeekTimer(other as Object) as Boolean
    return m.identity = other.identity
end function
function ObserveSeekTimer(field as String, callback as String) as Boolean
    return m.accept
end function
sub DetachSeekTimer(field as String)
    m.detached = true
end sub
function CreateSeekTimerFixture() as Object
    m.nextIdentity++
    return {identity:m.nextIdentity, accept:m.accept, ObserveField:ObserveSeekTimer, UnobserveField:DetachSeekTimer, IsSameNode:SameSeekTimer}
end function
function SeekTimerNode() as Object
    return m.source
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodGen = 5
    m.audioMenuPlaybackSerial = 7
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video = {position:10, duration:100, content:{}, state:"playing"}
    m.vodDuration = 100
    m.progressFill = {width:111}
    m.vodSeekBubble = {visible:false}
    m.vodSeekLbl = {text:""}
    m.accept = true
    m.nextIdentity = 0
    SeekBy(15)
    check_value("Accepted seek exposes destination without changing observed fill", true, m.video.seek = 25 and m.vodSeekBubble.visible and m.vodSeekLbl.text = "Destino 0:25" and m.progressFill.width = 111)
    UpdateVodProgress(10)
    check_value("Unchanged current position leaves destination pending", true, m.vodSeekBubble.visible and m.progressFill.width = 111)
    UpdateVodProgress(25)
    check_value("Observed arrival clears destination and advances observed fill", true, not m.vodSeekBubble.visible and m.progressFill.width = 278)
    SeekBy(15)
    m.audioMenuPlaybackSerial++
    UpdateVodProgress(10)
    check_value("New attempt clears old destination", false, m.vodSeekBubble.visible)
    m.accept = false
    SeekBy(15)
    check_value("Failed timer registration cannot leave unbounded destination", false, m.vodSeekBubble.visible)
    m.accept = true
    SeekBy(15)
    old = m.vodSeekTimer
    SeekBy(-15)
    current = m.vodSeekTimer
    OnVodSeekIntentExpiry({source:old,GetRoSGNode:SeekTimerNode})
    check_value("Retired timer cannot clear successor", true, m.vodSeekBubble.visible and current <> invalid)
    OnVodSeekIntentExpiry({source:current,GetRoSGNode:SeekTimerNode})
    check_value("Owned expiry hides unconfirmed target", false, m.vodSeekBubble.visible)
    print "FAILURES="; m.failures
end sub
