function SameNode(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub AddNodeField(name as String, kind as String, alwaysNotify as Boolean)
end sub
function ObserveNode(field as String, callback as String) as Boolean
    m.observed = callback
    return m.denied <> true
end function
sub UnobserveNode(field as String)
    m.observed = invalid
end sub
function CreateVisual(kind as String) as Object
    m.childCount++
    node = {visible:false}
    if kind = "BusySpinner"
        node.poster = {}
        m.spinner = node
    else if kind = "Label"
        m.label = node
    end if
    return node
end function
function ArtNode(identifier as String) as Object
    return {identifier:identifier,visible:true,childCount:0, IsSameNode:SameNode, AddField:AddNodeField, ObserveField:ObserveNode, UnobserveField:UnobserveNode, CreateChild:CreateVisual}
end function
function FakeGridTimer() as Object
    if m.timerSerial = invalid then m.timerSerial = 0
    m.timerSerial++
    timer = ArtNode("timer" + m.timerSerial.ToStr())
    timer.denied = m.denyTimer
    return timer
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Dynamic
    return m.value
end function
function Notice(node as Object, value as Dynamic) as Object
    return {node:node,value:value,GetRoSGNode:EventNode,GetData:EventData}
end function
sub SendPosterStatus(node as Object, state as String)
    node.loadStatus = state
    OnGridPosterLoadStatus(Notice(node,state))
end sub
sub Main()
    m.failures = 0
    m.workingImageHosts = []
    m.workingImageHostSet = {}
    m.deadImageHosts = {}
    m.content = ArtNode("content")
    m.top = ArtNode("home")
    missing = ArtNode("missing")
    SetupGridPoster(missing, {}, 160, 240, "scaleToFill")
    check_value("Absent artwork has explicit static state and no animation", true, missing.label <> invalid and missing.label.text = "Sin portada" and missing.label.visible and missing.spinner.control = "stop")
    active = ArtNode("current")
    SetupGridPoster(active, {posterUrl:"https://fixture.invalid/art.png"}, 160, 240, "scaleToFill")
    check_value("Actual visible loading uses centered spinner and one shared deadline", true, active.spinner <> invalid and active.spinner.visible and active.spinner.control = "start" and active.spinner.translation[0] = 56 and active.spinner.translation[1] = 96 and m.gridArtworkTimer <> invalid)
    m.content.visible = false
    OnGridArtworkVisibility(Notice(m.content,false))
    check_value("Hidden content stops the spinner without retiring load", true, active.spinner.control = "stop" and not active.spinner.visible and active.observed <> invalid)
    m.content.visible = true
    OnGridArtworkVisibility(Notice(m.content,true))
    check_value("Visible content may resume only pending animation", true, active.spinner.control = "start")
    SendPosterStatus(active,"ready")
    check_value("Ready art hides indicator and label", true, active.spinner.control = "stop" and not active.label.visible)
    failed = ArtNode("failed")
    SetupGridPoster(failed,{posterUrl:"https://fixture.invalid/failed.png"},160,240,"scaleToFill")
    SendPosterStatus(failed,"failed")
    SendPosterStatus(failed,"failed")
    check_value("Exhausted artwork is distinguished from absent artwork", true, failed.spinner.control = "stop" and failed.label.visible and failed.label.text = "Portada no disponible" and failed.observed = invalid)
    pending = ArtNode("pending")
    SetupGridPoster(pending,{posterUrl:"https://fixture.invalid/pending.png"},160,240,"scaleToFill")
    oldTimer = m.gridArtworkTimer
    OnGridArtworkDeadline(Notice(oldTimer,"fire"))
    check_value("Deadline retires unresolved indicators", true, pending.spinner.control = "stop" and pending.label.text = "Portada no disponible" and pending.observed = invalid)
    RetireGridPosterArtwork()
    check_value("Grid replacement retires visibility observers and registry", true, m.gridArtworkOwners = invalid and m.content.observed = invalid and m.top.observed = invalid)
    SendPosterStatus(pending,"ready")
    check_value("Retired poster cannot become current", true, pending.label.text = "Portada no disponible" and m.gridArtworkOwners = invalid)
    successor = ArtNode("successor")
    SetupGridPoster(successor,{posterUrl:"https://fixture.invalid/new.png"},160,240,"scaleToFill")
    OnGridArtworkDeadline(Notice(oldTimer,"fire"))
    check_value("Old deadline cannot stop successor's indicator", true, successor.spinner.control = "start")
    RetireGridPosterArtwork()
    check_value("Replacement retires new load independently", true, successor.spinner.control = "stop" and successor.observed = invalid)
    m.denyTimer = true
    denied = ArtNode("denied")
    SetupGridPoster(denied,{posterUrl:"https://fixture.invalid/denied.png"},160,240,"scaleToFill")
    check_value("Deadline registration refusal leaves no active request or animation", true, denied.observed = invalid and (denied.uri = invalid or denied.uri = "") and denied.spinner.control = "stop" and denied.label.text = "Portada no disponible")
    RetireGridPosterArtwork()
    m.denyTimer = false
    m.content.denied = true
    hidden = ArtNode("visibility-denied")
    SetupGridPoster(hidden,{posterUrl:"https://fixture.invalid/bounded.png"},160,240,"scaleToFill")
    check_value("Unobservable visibility uses static bounded loading", true, hidden.spinner.control = "stop" and hidden.label.text = "Cargando…" and m.gridArtworkTimer <> invalid)
    SendPosterStatus(hidden,"ready")
    check_value("Static loading still resolves", true, not hidden.label.visible)
    RetireGridPosterArtwork()
    print "FAILURES=";m.failures
end sub
