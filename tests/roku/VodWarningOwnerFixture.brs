function SameDialog(other as Object) as Boolean
    return m.id = other.id
end function
sub IgnoreField(field as String)
end sub
function MakeDialog(id as String) as Object
    return {id:id, IsSameNode:SameDialog, UnobserveField:IgnoreField, close:false}
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Integer
    return m.choice
end function
function EventField() as String
    return m.field
end function
function WarningEvent(dlg as Object, field as String, choice as Integer) as Object
    return {node:dlg, field:field, choice:choice, GetRoSGNode:EventNode, GetData:EventData, GetField:EventField}
end function
sub RecordFocus(value as Boolean)
    m.focused = value
end sub
function FixtureChildren(count as Integer, first as Integer) as Object
    return []
end function
sub RemoveChildren(nodes as Object)
end sub
sub StartVodDetailPlayback(choice = "start" as String)
    m.starts += 1
end sub
sub ResetWarning()
    m.starts = 0
    m.vodDetailRequestOwner = invalid
    m.detailProbeTask = invalid
    m.vodDetailMode = "movie"
    m.vodDetailOverlay = {visible:true, GetChildren:FixtureChildren, RemoveChildren:RemoveChildren}
    m.content = {}
    m.rail = {}
    m.top = {SetFocus:RecordFocus, focused:false}
    m.vodDetailWarning = MakeDialog("current")
end sub
sub Main()
    m.failures = 0
    ResetWarning()
    current = m.vodDetailWarning
    OnVodDetailWarning(WarningEvent(MakeDialog("retired"), "buttonSelected", 0))
    check_value("Retired dialog does not start current selection", 0, m.starts)
    check_value("Retired dialog does not discard current warning", true, m.vodDetailWarning <> invalid)
    ResetWarning()
    current = m.vodDetailWarning
    OnVodDetailWarning(WarningEvent(current, "buttonSelected", 0))
    OnVodDetailWarning(WarningEvent(current, "buttonSelected", 0))
    check_value("Owner confirmation starts once", 1, m.starts)
    check_value("Owner confirmation consumes warning", true, m.vodDetailWarning = invalid)
    ResetWarning()
    current = m.vodDetailWarning
    OnVodDetailWarning(WarningEvent(current, "wasClosed", 1))
    check_value("Dismissal restores focus without playback", true, m.starts = 0 and m.top.focused)
    ResetWarning()
    current = m.vodDetailWarning
    CloseVodDetail()
    check_value("Leaving detail closes its warning", true, current.close and m.vodDetailWarning = invalid)
    OnVodDetailWarning(WarningEvent(current, "buttonSelected", 0))
    check_value("Leaving detail prevents queued confirmation", 0, m.starts)
    if IncludeProbeClose()
        ResetWarning()
        probe = {control:"RUN",UnobserveField:RecordUnobserve}
        m.detailProbeTask = probe
        CloseVodDetail()
        check_value("Closing a detail retires its probe and restores catalog focus", true, m.detailProbeTask = invalid and probe.control = "STOP" and probe.removed = "probeResult" and m.top.focused)
    end if
    print "FAILURES="; m.failures
end sub

sub RecordUnobserve(field as String)
    m.removed = field
end sub

sub RetireVodDetailPoster()
end sub
