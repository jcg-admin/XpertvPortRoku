function NoticeEventOwner() as Dynamic
    return m.owner
end function
function NoticeTimerMatches(timer as Object) as Boolean
    return m.timerId = timer.timerId
end function
sub RegisterNoticeCallback(field as String, callback as String)
    m.callback = callback
end sub
sub ClearNoticeCallback(field as String)
    m.callback = ""
end sub
function NewNoticeTimer() as Object
    m.timerCount += 1
    return {timerId:m.timerCount, IsSameNode:NoticeTimerMatches, ObserveField:RegisterNoticeCallback, UnobserveField:ClearNoticeCallback}
end function
sub ShowOSD()
end sub
sub Main()
    m.failures = 0
    m.timerCount = 0
    m.avInfo = {text:"",visible:false}
    FlashAV("Pausa")
    retired = m.avTimer
    FlashAV("Reproduciendo")
    active = m.avTimer
    check_value("Current feedback is visible and has an owner", true, m.avInfo.visible and m.avInfo.text = "Reproduciendo" and active.callback = "HideAV")
    check_value("Replacing feedback retires its previous timer", true, retired.control = "stop" and retired.callback = "")
    HideAV({GetRoSGNode:NoticeEventOwner, owner:retired})
    check_value("Previous timer cannot hide the current feedback", true, m.avInfo.visible)
    FlashAV("Audio")
    current = m.avTimer
    HideAV({GetRoSGNode:NoticeEventOwner, owner:invalid})
    check_value("Missing timer cannot hide the current feedback", true, m.avInfo.visible)
    HideAV({GetRoSGNode:NoticeEventOwner, owner:current})
    check_value("Current expiry hides feedback and releases its timer", true, not m.avInfo.visible and m.avTimer = invalid and current.control = "stop" and current.callback = "")
    FlashAV("Calidad")
    HideAV({GetRoSGNode:NoticeEventOwner, owner:current})
    check_value("Duplicate expiry cannot hide a later feedback", true, m.avInfo.visible and m.avInfo.text = "Calidad")
    print "FAILURES="; m.failures.ToStr()
end sub
