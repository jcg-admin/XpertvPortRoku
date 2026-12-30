function FixtureNetwork() as Object
    return m.device
end function
function FixtureInternetStatus() as Dynamic
    if m.samples = invalid then m.samples = 0
    m.samples = m.samples + 1
    return m.online
end function
function FixtureLinkStatus() as Dynamic
    return m.linked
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
sub OpenPin(stage as String, title as String, message as String)
    m.pinRequested = true
end sub
sub Main()
    m.failures = 0
    expectedLimits = "Sin observación directa: DNS · HTTP · PortalCore · CDN · Reproductor."
    if m.checkOwnedRuntimeLimits = true then expectedLimits = "Sin pruebas directas: DNS · HTTP · CDN. Portal y reproductor: estados locales declarados."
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
    device = {GetInternetStatus:FixtureInternetStatus, GetLinkStatus:FixtureLinkStatus, GetDisplayMode:FixtureDisplayMode, online:true, samples:0}
    m.device = device
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Online means cached Roku status only", "Internet (estado guardado por Roku): con conexión.", m.diagnostic.text)
    if m.checkSamples = true then check_value("A visible refresh samples Roku once", 1, device.samples)
    check_value("Other layers are explicitly not observed", expectedLimits, m.observability.text)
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
    if m.checkReopen = true
        m.top.visible = true
        m.device.online = false
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Reopened Settings can report cached offline", "Internet (estado guardado por Roku): sin conexión.", m.diagnostic.text)
        m.top.visible = false
        m.device.online = true
        OnSettingsShown({GetData:FixtureVisibility,shown:false})
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Queued show callback while hidden cannot update the snapshot", 3, device.samples)
        check_value("Cached offline remains displayed while hidden", "Internet (estado guardado por Roku): sin conexión.", m.diagnostic.text)
        m.top.visible = true
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("Reopening reads the recovered Roku cache exactly once", 4, device.samples)
        check_value("Reopening displays cached recovery, not live provider status", "Internet (estado guardado por Roku): con conexión.", m.diagnostic.text)
    end if
    if m.checkLayerSeparation = true
        m.device = device
        m.top.visible = true
        device.linked = true
        device.online = false
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("A local link does not establish Internet", "Red local: con enlace. Internet (estado guardado por Roku): sin conexión.", m.diagnostic.text)
        device.linked = false
        device.online = true
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("An absent link remains distinct from a recovered Internet cache", "Red local: sin enlace. Internet (estado guardado por Roku): con conexión.", m.diagnostic.text)
        device.linked = true
        device.online = invalid
        OnSettingsShown({GetData:FixtureVisibility,shown:true})
        check_value("An unavailable Internet sample is not a failed connection", "Red local: con enlace. Internet (estado guardado por Roku): no disponible.", m.diagnostic.text)
        check_value("Local observations do not imply DNS or content status", expectedLimits, m.observability.text)
    end if
    if m.checkRefresh
        m.top.visible = true
        m.device = device
        device.online = true
        m.idx = 3
        m.pinRequested = false
        ActivateSetting()
        check_value("Refresh reads current cached Roku connection", "Internet (estado guardado por Roku): con conexión.", m.diagnostic.text)
        check_value("Connection refresh does not open PIN dialog", false, m.pinRequested)
        check_value("Connection refresh leaves focus on its option", 3, m.idx)
        check_value("Refresh describes the source of the result", "Estado de red de Roku actualizado.", m.status.text)
        m.device = invalid
        ActivateSetting()
        check_value("Unavailable status does not report refresh success", "No se pudo consultar el estado de red de Roku.", m.status.text)
        check_value("Unavailable status remains distinct from offline", "Internet (estado guardado por Roku): no disponible.", m.diagnostic.text)
        countBefore = device.samples
        m.top.visible = false
        ActivateSetting()
        check_value("Hidden Settings cannot refresh from a stale activation", countBefore, device.samples)
    end if
    print "FAILURES=";m.failures
end sub
