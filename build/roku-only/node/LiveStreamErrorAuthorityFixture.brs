function ReadNode() as Object
    return m.node
end function
function SameNode(node as Object) as Boolean
    return m.identity = node.identity
end function
sub ObserveField(field as String, callback as String)
    m.handlers[field] = callback
end sub
function Api_OpTask(operation as String, arguments as Object) as Object
    m.created.Push({operation: operation, column: arguments.columnId})
    return {identity:"replacement", isSameNode:SameNode, ObserveField:ObserveField, handlers:{}}
end function
sub SetPlaybackUiState(state as String)
    m.ui.Push(state)
end sub
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.top = {state:"buffering"}
    m.ui = []
    m.created = []
    m.liveGen = 4
    m.liveChannelCode = "synthetic-channel"
    m.liveColumnId = 8
    m.liveLicAttempt = 0
    first = {identity:"first", generation:4, isSameNode:SameNode, control:"RUN"}
    m.licTask = first
    OnStreamError({GetRoSGNode:ReadNode, node:first})
    check_value("Owned current error installs one replacement in the same generation", true, m.created.Count() = 1 and m.licTask.identity = "replacement" and m.licTask.generation = 4 and first.control = "STOP")
    check_value("Fallback request preserves column-zero and existing observer contracts", true, m.created[0].column = 0 and m.licTask.handlers.error = "OnStreamError" and m.top.state = "buffering")
    OnStreamError({GetRoSGNode:ReadNode, node:first})
    check_value("Retired node in the same generation cannot fail replacement", true, m.top.state = "buffering" and m.ui.Count() = 0 and m.created.Count() = 1)
    m.top.state = "buffering"
    m.ui = []
    OnStreamError({GetRoSGNode:ReadNode, node:m.licTask})
    check_value("Current replacement error is terminal", true, m.top.state = "error" and m.top.stateGeneration = 4)
    check_value("Current replacement error does not request a third route", 1, m.created.Count())
    m.slbTask = {identity:"slb", generation:4, isSameNode:SameNode}
    m.top.state = "buffering"
    OnStreamError({GetRoSGNode:ReadNode, node:m.slbTask})
    check_value("Current SLB error remains terminal in Live mode", "error", m.top.state)
    m.osdMode = "vod"
    m.top.state = "playing"
    m.ui = []
    OnStreamError({GetRoSGNode:ReadNode, node:m.licTask})
    check_value("Late Live error never replaces the current VOD state", true, m.top.state = "playing" and m.ui.Count() = 0)
    m.osdMode = "live"
    m.top.state = "buffering"
    m.licTask.generation = 3
    OnStreamError({GetRoSGNode:ReadNode, node:m.licTask})
    check_value("Current node with retired Live generation does not fail playback", "buffering", m.top.state)
    print "FAILURES="; m.failures.ToStr()
end sub
