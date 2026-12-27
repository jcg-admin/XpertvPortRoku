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
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodGen = 6
    m.vodDuration = 30
    m.video = {position: 7.75}
    m.metadataUpdates = 0
    m.progress = []
    retired = {identity:"first", generation:6, IsSameNode:SameTask, UnobserveField:RemoveObserver, control:"RUN"}
    replacement = {identity:"second", generation:6, IsSameNode:SameTask, UnobserveField:RemoveObserver, control:"RUN"}
    m.vodDurTask = retired
    StopVodDurTask()
    check_value("Retirement stops old duration task and removes its observer", true, m.vodDurTask = invalid and retired.cancelled and retired.control = "STOP" and retired.removed = "duration")
    m.vodDurTask = replacement
    OnVodDurDone({GetRoSGNode:ReadNode, GetData:ReadDuration, node:retired, duration:120})
    check_value("Retired task cannot publish the same duration as its replacement", true, m.vodDuration = 30 and m.metadataUpdates = 0 and m.progress.Count() = 0)
    replacement.generation = 5
    OnVodDurDone({GetRoSGNode:ReadNode, GetData:ReadDuration, node:replacement, duration:120})
    check_value("Matching node with retired generation cannot publish duration", 30, m.vodDuration)
    replacement.generation = 6
    OnVodDurDone({GetRoSGNode:ReadNode, GetData:ReadDuration, node:replacement, duration:60})
    check_value("Existing probe quality threshold remains unchanged", 30, m.vodDuration)
    OnVodDurDone({GetRoSGNode:ReadNode, GetData:ReadDuration, node:replacement, duration:120})
    check_value("Current task publishes the same duration", 120, m.vodDuration)
    check_value("Current task refreshes metadata once", 1, m.metadataUpdates)
    check_value("Progress refresh keeps whole-second playhead", true, m.progress.Count() = 1 and m.progress[0] = 7)
    StopVodDurTask()
    OnVodDurDone({GetRoSGNode:ReadNode, GetData:ReadDuration, node:replacement, duration:150})
    check_value("Ownerless queued result does not reappear after clearing", true, m.vodDuration = 120 and m.metadataUpdates = 1)
    print "FAILURES="; m.failures.ToStr()
end sub
