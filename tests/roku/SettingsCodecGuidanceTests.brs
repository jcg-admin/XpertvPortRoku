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
    return {modelName:"Fixture", avc:true, hevc:m.hevc}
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
function PcBridge_LoadHost() as String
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
    m.hevc = false
    m.host = ""
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Disabled Bridge suggests a compatible alternative", "El Puente PC está desactivado. Si hay una variante H.264 compatible, puedes reproducirla sin PC.", m.codec2.text)
    m.host = "fixture.invalid:8787"
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Configured Bridge is not reported as available", "El Puente PC está configurado, pero su disponibilidad no se ha verificado.", m.codec2.text)
    m.hevc = invalid
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Unknown codec does not inherit prior Bridge guidance", "", m.codec2.text)
    print "FAILURES=";m.failures
end sub
