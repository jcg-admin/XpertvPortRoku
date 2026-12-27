function ReadNode() as Object
    return m.node
end function
function ReadDuration() as Integer
    return m.duration
end function
function SameTask(node as Object) as Boolean
    return m.identity = node.identity
end function
sub RemoveObserver(field as String)
    m.removed = field
end sub
sub UpdateVodOsdMeta()
    m.metadataUpdates = m.metadataUpdates + 1
end sub
sub UpdateVodProgress(position as Integer)
    m.progress.Push(position)
end sub
sub DeliverDuringUnobserve(field as String)
    m.removed = field
    OnVodDurDone({GetRoSGNode:ReadNode, GetData:ReadDuration, node:m, duration:120})
end sub

sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodGen = 6
    m.vodDuration = 30
    m.video = {position:7.75}
    m.metadataUpdates = 0
    m.progress = []
    owner = {identity:"retiring", generation:6, IsSameNode:SameTask, UnobserveField:DeliverDuringUnobserve}
    m.vodDurTask = owner
    StopVodDurTask()
    check_value("Notification during retirement cannot change duration or progress", true, m.vodDuration = 30 and m.metadataUpdates = 0 and m.progress.Count() = 0)
    check_value("Retirement still cancels and stops the former owner", true, m.vodDurTask = invalid and owner.cancelled and owner.control = "STOP" and owner.removed = "duration")
    print "FAILURES="; m.failures.ToStr()
end sub
