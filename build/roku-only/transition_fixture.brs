function dlg_same(other as Object) as Boolean
    return m.uid = other.uid
end function
sub ignore_observer(field as String)
end sub
function synthetic_dialog(uid as String) as Object
    return {uid: uid, isSameNode: dlg_same, UnobserveField: ignore_observer, close: false}
end function
function event_node() as Object
    return m.node
end function
function event_data() as Integer
    return m.choice
end function
function event_field() as String
    return "buttonSelected"
end function
function synthetic_event(node as Object, choice as Integer) as Object
    return {node: node, choice: choice, GetData: event_data, GetRoSGNode: event_node, GetField: event_field}
end function
sub fake_focus(focus as Boolean)
    m.focused = focus
end sub
function fake_children(count as Integer, first as Integer) as Object
    return []
end function
sub fake_remove(nodes as Object)
end sub
sub RenderVodDetail()
    m.renderedError = m.vodErrorActive
end sub
sub RenderGrid()
    m.renderedError = m.vodErrorActive
end sub
sub StartVodDetailPlayback()
    m.detailStarts = m.detailStarts + 1
end sub
sub DoOpenItem(idx as Integer)
    m.directIndexStarts = m.directIndexStarts + 1
end sub
sub OpenItem(idx as Integer)
    m.checkedStarts = m.checkedStarts + 1
end sub
function PcBridge_LoadHost() as String
    return ""
end function
function Hardware_CodecSupported(device as Object, codec as String) as Boolean
    return codec = "H.264/AVC"
end function
function VodCodecForItem(item as Object) as String
    if item.codec <> invalid then return item.codec
    return ""
end function
function VodCodecKey(item as Object) as String
    return item.key
end function
function ItemCode(item as Object) as String
    return item.key
end function
sub SaveVodCodec(key as String, code as String, codec as String)
    m.inferred = m.inferred + 1
end sub
function Tern(check as Boolean, yes as String, no as String) as String
    if check then return yes
    return no
end function
sub ResetScope()
    m.detailStarts = 0
    m.directIndexStarts = 0
    m.checkedStarts = 0
    m.inferred = 0
    m.vodErrorActive = false
    m.vodDetailMode = "movie"
    m.codecWarningDlg = invalid
    m.vodDetailWarning = invalid
    m.top = {SetFocus: fake_focus, hardwareInfo: {hevc: false}}
    m.vodDetailOverlay = {visible: true, GetChildren: fake_children, RemoveChildren: fake_remove}
    m.content = {visible: false}
    m.rail = {visible: false}
    m.detailTask = invalid
    m.detailProbeTask = invalid
    m.lastVodPlaybackItem = {key: "incompatible"}
    m.items = [{key: "compatible"}]
end sub
sub Main()
    m.failures = 0
    h = Help_Get("VOD-005")
    check_value("no Desktop recommendation", 0, Instr(1, LCase(h.action), "puente pc"))
    check_value("offers compatible alternatives", true, Instr(1, h.action, "H.264") > 0)
    ResetScope()
    old = synthetic_dialog("old")
    current = synthetic_dialog("current")
    m.vodDetailWarning = current
    OnVodDetailWarning(synthetic_event(old, 0))
    check_value("late detail confirmation does not start", 0, m.detailStarts)
    active = false
    if m.vodDetailWarning <> invalid then active = m.vodDetailWarning.IsSameNode(current)
    check_value("late detail confirmation preserves current dialog", true, active)

    ResetScope()
    m.vodDetailWarning = current
    OnVodDetailWarning(synthetic_event(current, 0))
    OnVodDetailWarning(synthetic_event(current, 0))
    check_value("confirmation is consumed exactly once", 1, m.detailStarts)
    check_value("current dialog disposed", true, current.close and m.vodDetailWarning = invalid)

    ResetScope()
    canceled = synthetic_dialog("canceled")
    m.vodDetailWarning = canceled
    OnVodDetailWarning(synthetic_event(canceled, 1))
    check_value("cancel does not play", 0, m.detailStarts)
    check_value("cancel closes owned dialog and restores focus", true, canceled.close and m.top.focused = true)

    ResetScope()
    m.vodErrorActive = true
    m.vodErrorCode = "VOD-005"
    m.vodDetailWarning = synthetic_dialog("exit")
    m.gridState = "nohevc"
    CloseVodDetail()
    check_value("leaving title clears incompatible panel", false, m.vodErrorActive)
    check_value("leaving title clears grid incompatibility", "ready", m.gridState)
    check_value("leaving title clears modal", true, m.vodDetailWarning = invalid)

    ResetScope()
    ep = synthetic_dialog("episode")
    m.codecWarningDlg = ep
    m.codecPendingIdx = 0
    m.codecPendingKey = "incompatible"
    OnCodecWarningButton(synthetic_event(ep, 0))
    check_value("changed episode identity does not open", 0, m.directIndexStarts + m.checkedStarts)

    ResetScope()
    new_ep = synthetic_dialog("valid")
    m.codecWarningDlg = new_ep
    m.codecPendingIdx = 0
    m.codecPendingKey = "compatible"
    OnCodecWarningButton(synthetic_event(new_ep, 0))
    check_value("current episode uses normal selection path", 1, m.checkedStarts)
    check_value("confirmation was not retained for next selection", "", m.codecWarningAcceptedKey)

    ResetScope()
    ShowVodPlaybackError(true)
    check_value("unknown codec remains unknown", 0, m.inferred)
    check_value("actual incompatibility still shows error", "VOD-005", m.vodErrorCode)
    ResetScope()
    previous = synthetic_dialog("first-title")
    m.vodDetailWarning = previous
    m.vodErrorActive = true
    CloseVodDetail()
    m.vodDetailItem = {key: "second-title", codec: "H.264/AVC"}
    m.vodDetailMode = "movie"
    OnVodDetailWarning(synthetic_event(previous, 0))
    PlayVodDetail()
    check_value("compatible successor starts once on current action", 1, m.detailStarts)
    check_value("compatible successor has no prior panel", false, m.vodErrorActive)
    print "FAILURES="; m.failures
end sub
