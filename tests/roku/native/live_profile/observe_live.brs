' Perfil temporal: lee Video y emite sólo campos permitidos. No cambia reproducción.
sub XprAttachLiveProbe()
    m.xprAttempt = 0
    m.xprActive = false
    m.xprClock = CreateObject("roTimespan")
    m.xprTimer = CreateObject("roSGNode", "Timer")
    m.xprTimer.duration = 1
    m.xprTimer.repeat = true
    m.xprTimer.ObserveField("fire", "XprLiveTick")
    m.video.ObserveField("state", "XprLiveState")
    m.video.ObserveField("bufferingStatus", "XprLiveBuffer")
    if m.video.HasField("downloadedSegment")
        m.video.ObserveField("downloadedSegment", "XprLiveDownload")
    end if
    m.top.ObserveField("visible", "XprLiveVisibility")
end sub

sub XprArmLiveProbe(isLive as Boolean)
    m.xprActive = false
    m.xprTimer.control = "stop"
    if not isLive then return
    m.xprAttempt = m.xprAttempt + 1
    m.xprEmitted = 0
    m.xprClock.Mark()
    m.xprActive = true
    XprEmitLive("source_start", invalid)
    m.xprTimer.control = "start"
end sub

sub XprLiveTick(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.xprTimer) then return
    XprEmitLive("sample", invalid)
end sub

sub XprLiveState(event as Object)
    if not XprLiveNodeMatches(event.GetRoSGNode(), m.video) then return
    if event.GetData() <> m.video.state
        XprEmitLive("state_mismatch", invalid)
        return
    end if
    XprEmitLive("state", invalid)
end sub

sub XprLiveBuffer(event as Object)
    if not XprLiveNodeMatches(event.GetRoSGNode(), m.video) then return
    if m.video.state <> "buffering" then return
    XprEmitLive("buffer", invalid)
end sub

sub XprLiveDownload(event as Object)
    if not XprLiveNodeMatches(event.GetRoSGNode(), m.video) then return
    XprEmitLive("download", event.GetData())
end sub

sub XprLiveVisibility(event as Object)
    if not XprLiveNodeMatches(event.GetRoSGNode(), m.top) then return
    if m.top.visible
        XprEmitLive("shown", invalid)
    else
        XprEmitLive("hidden", invalid)
        m.xprActive = false
        m.xprTimer.control = "stop"
    end if
end sub

function XprLiveNodeMatches(node as Dynamic, owner as Dynamic) as Boolean
    if node = invalid or owner = invalid then return false
    return node.IsSameNode(owner)
end function

sub XprEmitLive(kind as String, segment as Dynamic)
    if not m.xprActive then return
    elapsed = m.xprClock.TotalMilliseconds()
    if elapsed >= 90000 or m.xprEmitted >= 179
        print "XPR_NATIVE_LIVE " + FormatJson({kind:"limit", attempt:m.xprAttempt, elapsed_ms:elapsed})
        m.xprActive = false
        m.xprTimer.control = "stop"
        return
    end if
    row = XprLiveRow(kind, m.xprAttempt, elapsed, m.video.state, m.video.position, m.video.errorCode, m.video.bufferingStatus, segment)
    m.xprEmitted = m.xprEmitted + 1
    print "XPR_NATIVE_LIVE " + FormatJson(row)
end sub

function XprLiveKnown(value as Dynamic, choices as Object) as Boolean
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    for each choice in choices
        if value = choice then return true
    end for
    return false
end function

function XprLiveBounded(value as Dynamic, low as Integer, high as Integer) as Boolean
    if value = invalid then return false
    name = LCase(Type(value))
    if not XprLiveKnown(name, ["integer","longinteger","float","double","roint","rointeger","rolonginteger","rofloat","rodouble"]) then return false
    return value >= low and value <= high
end function

function XprLiveRow(kind as String, attempt as Integer, elapsed as Integer, state as Dynamic, position as Dynamic, errorCode as Dynamic, buffer as Dynamic, segment as Dynamic) as Object
    row = {kind:kind, attempt:attempt, elapsed_ms:elapsed}
    ' No atribuir al intento nuevo la posición/estado anterior al control play.
    if kind = "source_start" or kind = "state_mismatch" or kind = "hidden" or kind = "shown" then return row
    if not XprLiveKnown(state, ["none","buffering","playing","paused","finished","stopped","error","stopping"]) then return row
    row.state = state
    if (state = "playing" or state = "paused" or state = "buffering") and XprLiveBounded(position, 0, 31536000)
        row.position_s = Int(position)
    end if
    if state = "error" and XprLiveBounded(errorCode, -999999999, 999999999) then row.error_code = Int(errorCode)
    if state = "buffering" and Type(buffer) = "roAssociativeArray"
        if XprLiveBounded(buffer.percentage, 0, 100) then row.buffer_pct = Int(buffer.percentage)
        if Type(buffer.isUnderrun) = "Boolean" or Type(buffer.isUnderrun) = "roBoolean" then row.underrun = buffer.isUnderrun
    end if
    if kind = "download" and Type(segment) = "roAssociativeArray"
        if XprLiveBounded(segment.status, -999999999, 999999999) then row.download_status = Int(segment.status)
        if XprLiveBounded(segment.segSequence, 0, 2147483647) then row.segment_seq = Int(segment.segSequence)
    end if
    return row
end function
