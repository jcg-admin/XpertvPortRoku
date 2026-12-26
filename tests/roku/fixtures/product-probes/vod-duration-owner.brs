function SameNode(node)
    return m.id = node.id
end function
function GetSource()
    return m.source
end function
function GetDuration()
    return m.duration
end function
function EventFor(source, duration)
    return {source: source, duration: duration, GetRoSGNode: GetSource, GetData: GetDuration}
end function
sub UpdateVodOsdMeta()
    m.metaUpdates = m.metaUpdates + 1
end sub
sub UpdateVodProgress(position)
    m.progressPosition = position
end sub
function CurPos()
    return 22
end function
sub Main()
    m.failures = 0
    m.vodGen = 7
    m.vodDuration = 100
    m.metaUpdates = 0
    m.progressPosition = -1
    m.osdMode = "vod"
    m.vodDurTask = {id: "active"}
    OnVodDurDone(EventFor({id:"retired", generation:7, isSameNode:SameNode}, 250))
    check_value("retired node cannot change duration", "100|0|-1", Snapshot())
    OnVodDurDone(EventFor({id:"active", generation:6, isSameNode:SameNode}, 250))
    check_value("old generation cannot change duration", "100|0|-1", Snapshot())
    OnVodDurDone(EventFor({id:"active", generation:7, isSameNode:SameNode}, 60))
    check_value("boundary duration cannot change OSD", "100|0|-1", Snapshot())
    OnVodDurDone(EventFor({id:"active", generation:7, isSameNode:SameNode}, 61))
    check_value("owned callback updates open VOD OSD", "61|1|22", Snapshot())
    m.osdMode = ""
    OnVodDurDone(EventFor({id:"active", generation:7, isSameNode:SameNode}, 150))
    check_value("hidden OSD does not refresh", "150|1|22", Snapshot())
    print "FAILURES=";m.failures
end sub
function Snapshot()
    return m.vodDuration.ToStr() + "|" + m.metaUpdates.ToStr() + "|" + m.progressPosition.ToStr()
end function
