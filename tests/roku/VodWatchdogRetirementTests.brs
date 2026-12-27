function NotifyWatchdogNode() as Object
    return m.node
end function
function IsSameWatchdog(other as Object) as Boolean
    return m.key = other.key
end function
sub DetachWatchdogField(field as String)
    m.events.Push(field)
    if m.scene.vodWatchTimer = invalid then m.revoked = true
    m.scene.notify({node:m, GetRoSGNode:NotifyWatchdogNode})
end sub
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
end sub
sub SetPlaybackUiState(value as String)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub Main()
    m.failures = 0
    m.notify = OnVodWatchdog
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 3
    m.video = {content:{},state:"buffering"}
    m.top = {}
    oldTask = {key:"A",vodGeneration:2,playbackAttempt:3,watchKind:"buffering",
        control:"start",events:[],scene:m,revoked:false,UnobserveField:DetachWatchdogField,IsSameNode:IsSameWatchdog}
    m.vodWatchTimer = oldTask
    RetireVodWatchdog()
    check_value("Retirement removes the timer observer", "fire", oldTask.events.Join(","))
    check_value("Ownership ends before detaching and stopping", true, oldTask.revoked and oldTask.control = "stop" and m.vodWatchTimer = invalid)
    newTask = {key:"B",vodGeneration:2,playbackAttempt:3,watchKind:"buffering",control:"start",IsSameNode:IsSameWatchdog}
    m.vodWatchTimer = newTask
    OnVodWatchdog({node:oldTask,GetRoSGNode:NotifyWatchdogNode})
    check_value("A late fire does not consume the new timer or fail VOD", true, m.vodWatchTimer.IsSameNode(newTask) and m.vodPlaybackState = "PLAYBACK_LOADING")
    print "FAILURES=";m.failures
end sub
