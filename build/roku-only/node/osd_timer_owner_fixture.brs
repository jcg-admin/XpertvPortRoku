function Owner() as Object
    return m.node
end function
function SameTimer(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
function Expiration(node as Object) as Object
    return {node:node, GetRoSGNode:Owner}
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.osd = {visible:true}
    m.liveOsd = {visible:false}
    expired = {fixtureId:"retired", IsSameNode:SameTimer}
    m.osdTimer = {fixtureId:"current", IsSameNode:SameTimer}
    HideOSD(Expiration(expired))
    check_value("Retired VOD timer cannot hide a newly displayed OSD", true, m.osd.visible)
    m.osd.visible = true
    HideOSD(Expiration(m.osdTimer))
    check_value("Current VOD timer can hide its overlay", false, m.osd.visible)
    m.osdMode = "live"
    m.osdTimer = {fixtureId:"current-live", IsSameNode:SameTimer}
    m.liveOsd.visible = true
    HideOSD(Expiration(m.osdTimer))
    check_value("Current Live timer still hides its overlay", false, m.liveOsd.visible)
    m.osdTimer = {fixtureId:"current-vod", IsSameNode:SameTimer}
    m.osd.visible = true
    HideOSD(Expiration(m.osdTimer))
    check_value("Current owner keeps its original expiry behavior", false, m.osd.visible)
    print "FAILURES="; m.failures.ToStr()
end sub
