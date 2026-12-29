function FixtureNetwork() as Object
    return m.device
end function
function FixtureInternetStatus() as Boolean
    return m.online
end function
function FixtureVisibility() as Boolean
    return m.shown
end function
function FixtureNode(name as String) as Object
    if name = "networkDiagnostic" then return m.diagnostic
    if name = "observabilityDiagnostic" then return m.observability
    return m.otherLabel
end function
function ReadAppTitleVersionLabel(info as Object) as String
    return "XuperTV fixture"
end function
function Hardware_Detect() as Object
    return {modelName:"Fixture", avc:m.avc, hevc:m.hevc}
end function
function HardwareSupportStatusText(value as Dynamic) as String
    return "fixture"
end function
function FixtureDisplayMode() as String
    return "1080p"
end function
function Hardware_Mark(value as Dynamic) as String
    return "fixture"
end function
function CodecMarkColor(value as Dynamic) as String
    return "fixture"
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function v4a10() as Boolean
    return false
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
sub HighlightSettings()
end sub
sub RefreshBridgeLabel()
end sub
function PcBridge_LoadHost() as String
    m.hostReads++
    return m.host
end function
sub Main()
    m.failures = 0
    m.diagnostic = {text:""}
    m.observability = {text:""}
    m.top = {FindNode:FixtureNode, diagnostic:m.diagnostic, observability:m.observability, otherLabel:{}}
    m.info = {}
    m.avcMark = {}
    m.hevcMark = {}
    m.codec = {}
    m.codec2 = {}
    m.labels = [{},{},{},{},{}]
    m.bgs = [{},{},{},{},{}]
    m.status = {}
    m.device = invalid
    m.avc = true
    m.hevc = false
    m.hostReads = 0
    m.host = ""
    m.idx = 3
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Standalone Settings never reads an optional desktop host", 0, m.hostReads)
    check_value("Codec guidance stays native without desktop instructions", true, Instr(1,m.codec2.text,"compatible") > 0 and Instr(1,m.codec2.text,"Puente") = 0)
    check_value("Hidden Change PIN returns focus to Configure PIN", 2, m.idx)
    check_value("H.264 native capability remains visible", true, Instr(1,m.codec.text,"H.264 compatible") > 0)
    print "FAILURES="; m.failures.ToStr()
end sub
