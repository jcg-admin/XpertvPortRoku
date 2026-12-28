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
    if CheckVodDurationRegistration() then CheckDurationTaskRegistration()
    print "FAILURES="; m.failures.ToStr()
end sub


function CreateDurationFixtureTask() as Object
    return m.allocatedTask
end function

function ObserveDuration(field as String, callback as String) as Boolean
    m.observedField = field
    m.callback = callback
    return m.observeAccepted
end function

sub CheckDurationTaskRegistration()
    prior = {identity:"prior-duration", generation:6, control:"RUN",
        IsSameNode:SameTask, UnobserveField:RemoveObserver}
    m.vodDurTask = prior
    rejected = {identity:"rejected-duration", ObserveField:ObserveDuration,
        UnobserveField:RemoveObserver, observeAccepted:false}
    m.allocatedTask = rejected
    StartVodDurTask("fixture-before", {attempt:"before"})
    check_value("Previous duration task retires when selection changes", true, prior.cancelled = true and prior.control = "STOP" and prior.removed = "duration")
    check_value("Unobserved duration task cannot start or take ownership", true, m.vodDurTask = invalid and rejected.control <> "RUN")

    accepted = {identity:"accepted-duration", ObserveField:ObserveDuration,
        UnobserveField:RemoveObserver, observeAccepted:true, IsSameNode:SameTask}
    m.allocatedTask = accepted
    StartVodDurTask("fixture-current", {attempt:"current"})
    check_value("Observed duration task keeps current context and runs", true, m.vodDurTask.IsSameNode(accepted) and accepted.generation = 6 and accepted.url = "fixture-current" and accepted.headers.attempt = "current" and accepted.control = "RUN" and accepted.callback = "OnVodDurDone")
end sub
