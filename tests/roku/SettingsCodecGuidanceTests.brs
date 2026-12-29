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
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    if m.standalone
        check_value("Native guidance suggests a compatible alternative", true, Instr(1, m.codec2.text, "reproducción directa") > 0)
    else
        check_value("Disabled Bridge suggests a compatible alternative", "El Puente PC está desactivado. Si hay una variante H.264 compatible, puedes reproducirla sin PC.", m.codec2.text)
    end if
    m.host = "fixture.invalid:8787"
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    if m.standalone
        check_value("Configured desktop host does not change native guidance", true, Instr(1, m.codec2.text, "reproducción directa") > 0 and m.hostReads = 0)
    else
        check_value("Configured Bridge is not reported as available", "El Puente PC está configurado, pero su disponibilidad no se ha verificado.", m.codec2.text)
    end if
    m.hevc = invalid
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Unknown codec does not inherit prior Bridge guidance", "", m.codec2.text)
    if m.checkFullPolicy = true
        check_value("Unknown support keeps its neutral color", "0x94A3B8FF", m.codec.color)
        m.hevc = true
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Two supported codecs stay in the positive state", true, m.codec.color = "0x34D399FF" and m.codec2.text = "")
        m.avc = false
        m.hevc = false
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Two unsupported codecs stay in the warning state", true, m.codec.color = "0xFF5A6EFF" and m.codec2.text = "")
        m.avc = invalid
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Unknown AVC remains distinct from a rejection", "0x94A3B8FF", m.codec.color)
        expectedHostReads = 2
        if m.standalone then expectedHostReads = 0
        check_value("Codec guidance retains its profile-specific host policy", expectedHostReads, m.hostReads)
    end if
    if m.checkHevcOnly = true
        m.avc = false
        m.hevc = true
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Reported HEVC support is not a dual rejection", "Perfil HEVC probado: compatible. Perfil H.264 probado: no compatible.", m.codec.text)
        check_value("HEVC-only support carries no Bridge suggestion", "", m.codec2.text)
    end if
    print "FAILURES=";m.failures
end sub
