function VodCodecForItem(item as Object) as String
    return m.observedCodec
end function
function VodCodecKey(item as Object) as String
    return "synthetic"
end function
function ItemCode(item as Object) as String
    return "fixture"
end function
sub SaveVodCodec(key as String, itemCode as String, codec as String)
    m.observedCodec = codec
    m.writes = m.writes + 1
end sub
function Tern(choice as Boolean, yes as String, no as String) as String
    if choice then return yes
    return no
end function
sub RenderVodDetail()
    m.details = m.details + 1
end sub
sub RenderGrid()
    m.grids = m.grids + 1
end sub
sub FocusStub(focus as Boolean)
end sub
sub Main()
    m.failures = 0
    m.top = {hardwareInfo:{hevc:false}, SetFocus:FocusStub}
    m.lastVodPlaybackItem = {}
    m.observedCodec = ""
    m.writes = 0
    m.vodDetailMode = "movies"
    m.vodDetailOverlay = {}
    m.content = {}
    m.rail = {}
    m.details = 0
    m.grids = 0
    ShowVodPlaybackError(true)
    check_value("Generic format error does not create codec evidence", ":0", m.observedCodec + ":" + m.writes.ToStr())
    check_value("Format error keeps fallback CTA and detail rendering", "VOD-005:1", m.vodErrorCode + ":" + m.details.ToStr())
    m.observedCodec = "H.265/HEVC"
    m.writes = 0
    ShowVodPlaybackError(true)
    check_value("Explicit codec evidence is not rewritten or removed", "H.265/HEVC:0", m.observedCodec + ":" + m.writes.ToStr())
    m.vodDetailMode = ""
    ShowVodPlaybackError(false)
    check_value("Non-format error still renders catalog with distinct code", "VOD-002:1", m.vodErrorCode + ":" + m.grids.ToStr())
    check_value("Catalog is visible after returning to grid", true, m.content.visible and m.rail.visible)
    print "FAILURES="; m.failures.ToStr()
end sub
