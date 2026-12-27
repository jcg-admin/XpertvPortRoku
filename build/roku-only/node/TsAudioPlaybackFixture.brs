function ReadNode() as Object
    return m.node
end function
function ReadData() as Dynamic
    return m.data
end function
function SameNode(node as Object) as Boolean
    return m.identity = node.identity
end function
sub Unobserve(field as String)
    m.removed.Push(field)
end sub
sub RenderPlayerMenu()
end sub
sub PlayUrl(url as String, headers as Dynamic, live as Boolean, fmt as String)
    m.opens.Push({url: url, headers: headers, live: live, fmt: fmt, retired: m.tsProxyTask = invalid})
end sub
sub Main()
    m.failures = 0
    m.opens = []
    m.menuOpen = false
    m.vodGen = 2
    m.vodTargetAudioIdx = 1
    m.manualAudioSet = true
    m.vodDirectUrl = "synthetic-ts-source"
    m.vodDirectHeaders = { marker: "synthetic-context" }
    raw = FormatJson([{lang: "en"}, {lang: "es"}])
    owner = {identity: "current", generation: 2, isSameNode: SameNode, UnobserveField: Unobserve, removed: [], proxyUrl: "synthetic-local-proxy", detectedTracksJson: raw, selectedAudioIdx: 1}
    other = {identity: "retired", generation: 2, isSameNode: SameNode}
    m.tsProxyTask = owner
    OnTsProxyReady({GetRoSGNode: ReadNode, GetData: ReadData, node: other, data: true})
    check_value("Foreign ready event cannot launch playback", 0, m.opens.Count())
    owner.generation = 1
    OnTsProxyReady({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: true})
    check_value("Retired generation cannot launch playback", 0, m.opens.Count())
    owner.generation = 2
    OnTsProxyReady({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: true})
    check_value("Owned ready starts finite TS with original local route", true, m.opens.Count() = 1 and m.opens[0].url = "synthetic-local-proxy" and m.opens[0].fmt = "ts" and not m.opens[0].live)
    OnTsProxyTracks({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: "[]"})
    check_value("Queued track list cannot substitute current result", invalid, m.tsAudioTracks)
    OnTsProxyTracks({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: raw})
    check_value("Current track list publishes validated selection", true, m.tsAudioTracks.Count() = 2 and m.tsActiveAudioIdx = 1)
    OnTsProxyError({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: "synthetic_failure"})
    check_value("Owned error retires task before restoring direct source and context", true, m.opens.Count() = 2 and m.opens[1].retired and m.opens[1].url = "synthetic-ts-source" and m.opens[1].headers.marker = "synthetic-context")
    check_value("Retirement clears track selection and removes three observers", true, owner.stopReq and owner.control = "STOP" and owner.removed.Count() = 3 and m.tsAudioTracks = invalid and m.vodTargetAudioIdx = -1 and not m.manualAudioSet)
    OnTsProxyError({GetRoSGNode: ReadNode, GetData: ReadData, node: owner, data: "synthetic_duplicate"})
    check_value("Retired error cannot relaunch direct source", 2, m.opens.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
