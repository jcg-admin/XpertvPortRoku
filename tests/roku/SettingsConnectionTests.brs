function FixtureNetwork() as Object
    return m.device
end function
function FixtureInternetStatus() as Boolean
    if m.samples = invalid then m.samples = 0
    m.samples = m.samples + 1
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
    return {modelName:"Fixture", avc:true, hevc:true}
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
    return true
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
sub HighlightSettings()
end sub
sub RefreshBridgeLabel()
end sub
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
    m.labels = [{},{},{},{}]
    m.bgs = [{},{},{},{}]
    m.status = {}
    device = {GetInternetStatus:FixtureInternetStatus, online:true, samples:0}
    m.device = device
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Online means cached Roku status only", "Internet (estado guardado por Roku): con conexión.", m.diagnostic.text)
    if m.checkSamples = true then check_value("A visible refresh samples Roku once", 1, device.samples)
    check_value("Other layers are explicitly not observed", "Sin observación directa: DNS · HTTP · PortalCore · CDN · Reproductor.", m.observability.text)
    m.device.online = false
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Offline stays distinct from Portal failure", "Internet (estado guardado por Roku): sin conexión.", m.diagnostic.text)
    m.device = invalid
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Missing device state is not offline", "Internet (estado guardado por Roku): no disponible.", m.diagnostic.text)
    OnSettingsShown({GetData:FixtureVisibility,shown:false})
    check_value("Hidden settings retain last displayed snapshot", "Internet (estado guardado por Roku): no disponible.", m.diagnostic.text)
    if m.checkSamples = true
        m.device = device
        m.top.visible = false
        OnSettingsShown({GetData:FixtureVisibility,shown:false})
        check_value("A hidden refresh samples no status", 2, device.samples)
    end if
    print "FAILURES=";m.failures
end sub
