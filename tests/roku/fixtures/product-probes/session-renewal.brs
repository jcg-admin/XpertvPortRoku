function Payload()
    return m.data
end function

function SourceNode()
    return m.node
end function

function SameNode(node)
    return m.id = node.id
end function

function EventFor(data, node)
    return {data: data, node: node, GetData: Payload, GetRoSGNode: SourceNode}
end function

sub RenderGrid()
    m.redraw = m.redraw + 1
end sub

sub LoadCategoriesForSection(retrying = false as Boolean)
    m.calls = m.calls + 1
    m.retryArgument = retrying
    m.retryColumns = false
    m.catTask = {id: "renewed", IsSameNode: SameNode}
end sub

sub Main()
    m.failures = 0
    m.nav = [{id: "vivo"}, {id: "vod"}]
    m.navIdx = 0
    m.catTask = {id: "old", IsSameNode: SameNode}
    m.gridState = "ready"
    m.top = {sessionRenewed: true}
    m.started = true
    m.retryColumns = true
    m.calls = 0
    m.redraw = 0
    OnStart(EventFor(true, invalid))
    OnStart(EventFor(true, invalid))
    check_value("renewed callback consumes signal and replaces task", "1 renewed false true", m.calls.ToStr() + " " + m.catTask.id + " " + FormatJson(m.top.sessionRenewed) + " " + FormatJson(m.retryArgument))
    OnCategoriesError(EventFor("synthetic old transport error", {id: "old"}))
    check_value("retired task error preserves catalogue", "ready 0", m.gridState + " " + m.redraw.ToStr())
    m.navIdx = 1
    OnCategoriesError(EventFor("synthetic current off-section", {id: "renewed"}))
    check_value("off-section error preserves catalogue", "ready 0", m.gridState + " " + m.redraw.ToStr())
    m.navIdx = 0
    OnCategoriesError(EventFor("synthetic current transport error", {id: "renewed"}))
    check_value("active task error renders once", "error 1", m.gridState + " " + m.redraw.ToStr())
    print "FAILURES=";m.failures
end sub
