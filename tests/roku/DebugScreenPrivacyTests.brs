function FixtureApp() as Object
    return {}
end function
function ReadAppTitleVersionLabel(app as Object) as String
    return "Canal sintético 1.2.3"
end function
function v4a25() as Object
    return {sn:"synthetic-serial", drmId:"fixture-device", userId:"synthetic-account", portalCode:"synthetic-portal"}
end function
function v4a21() as Object
    return m.kit
end function
function CoerceInteger(value as Dynamic) as Integer
    return value
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function FixtureScene() as Object
    return m.scene
end function
function FindHome(id as String) as Object
    return m.home
end function
function FindPlayer(id as String) as Object
    return m.player
end function
function Hardware_Detect() as Object
    return invalid
end function
sub Main()
    m.failures = 0
    device = {modelName:"Modelo sintético", model:"model-fixture"}
    player = {detectedVideoFormat:"AVC"}
    home = {hardwareInfo:device, player:player, FindNode:FindPlayer}
    m.top = {scene:{otaInfo:"synthetic-endpoint", home:home, FindNode:FindHome}, GetScene:FixtureScene}
    m.info = {}
    m.kit = {_source:"ota", kitVersion:7}
    Fill()
    output = m.info.text
    check_value("Account identity never rendered", true, Instr(1, output, "synthetic-account") = 0)
    check_value("Device identifier never rendered, including prefixes", true, Instr(1, output, "fixture-de") = 0)
    check_value("Serial never rendered, including prefixes", true, Instr(1, output, "synthetic-se") = 0)
    check_value("Portal identifier never rendered", true, Instr(1, output, "synthetic-portal") = 0)
    check_value("Freeform OTA diagnostics never rendered", true, Instr(1, output, "synthetic-endpoint") = 0)
    check_value("Channel version remains usable", true, Instr(1, output, "Canal sintético 1.2.3") > 0)
    check_value("Stored OTA origin cannot be shown as active", true, Instr(1, output, "paquete local v7") > 0 and Instr(1, output, "GitHub OTA") = 0)
    check_value("Device model remains usable", true, Instr(1, output, "Modelo sintético") > 0)
    check_value("Known codec remains usable", true, Instr(1, output, "AVC") > 0)
    m.kit = invalid
    Fill()
    check_value("Missing kit uses local label without a version", true, Instr(1, m.info.text, "auto-activado (paquete local)") > 0)
    m.kit = {_source:"fixture-private-origin", kitVersion:0}
    Fill()
    check_value("Unknown origin stays local with its known numeric version", true, Instr(1, m.info.text, "auto-activado (paquete local v0)") > 0 and Instr(1, m.info.text, "fixture-private-origin") = 0)
    print "FAILURES="; m.failures
end sub
