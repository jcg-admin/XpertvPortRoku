function SameNode(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
sub ObserveField(field as String, callback as String)
end sub
function FixtureTimer() as Object
    m.nextTimer = m.nextTimer + 1
    return {fixtureId:m.nextTimer, IsSameNode:SameNode, ObserveField:ObserveField}
end function
function EventOwner() as Object
    return m.owner
end function
sub Main()
    m.failures = 0
    m.nextTimer = 0
    m.player = {}
    m.recoveryState = "IDLE"
    ShowFavToast("Agregado")
    retired = m.favToastTimer
    ShowFavToast("Quitado")
    current = m.favToastTimer
    check_value("New toast stops old timer and keeps the duration", true, retired.control = "stop" and current.duration = 2.4 and not current.repeat)
    OnFavToastHide({owner:retired, GetRoSGNode:EventOwner})
    check_value("Retired timer cannot hide the newer favorite toast", "Quitado", m.player.statusMessage)
    OnFavToastHide({owner:current, GetRoSGNode:EventOwner})
    check_value("Owned expiry clears and consumes the toast once", true, m.player.statusMessage = "" and m.favToastTimer = invalid)
    m.player.statusMessage = "Aviso posterior"
    OnFavToastHide({owner:current, GetRoSGNode:EventOwner})
    check_value("Repeated expiry cannot hide a newer notification", "Aviso posterior", m.player.statusMessage)
    ShowFavToast("Temporal")
    current = m.favToastTimer
    m.recoveryState = "RECOVERING"
    m.player.statusMessage = "Recuperando"
    OnFavToastHide({owner:current, GetRoSGNode:EventOwner})
    check_value("Current toast expiry preserves recovery feedback", "Recuperando", m.player.statusMessage)
    print "FAILURES=";m.failures
end sub
