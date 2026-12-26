sub Main()
    m.failures = 0
    m.savedHost = ""
    m.top = {GetScene: FixtureScene}
    m.scene = {}
    m.stored = 0
    m.pings = 0
    OpenBridgeDialog()
    prompt = m.scene.dialog.message[0]
    check_value("Bridge example does not expose a concrete address", true, Instr(1, prompt, "192.") = 0)
    check_value("Bridge example explains address and port", true, Instr(1, prompt, "IP:puerto") > 0)
    check_value("A new setting leaves the input blank", "", m.scene.dialog.text)
    m.savedHost = "bridge-fixture.invalid:4567"
    OpenBridgeDialog()
    check_value("Opening an existing setting retains its value", m.savedHost, m.scene.dialog.text)
    check_value("Opening settings does not save or ping", 0, m.stored + m.pings)
    print "FAILURES="; m.failures
end sub

function FixtureKeyboard() as Object
    return {ObserveField: FixtureObserve}
end function

sub FixtureObserve(field as String, callback as String)
end sub

function FixtureScene() as Object
    return GetGlobalAA().scene
end function

function PcBridge_LoadHost() as String
    return m.savedHost
end function

sub PcBridge_SaveHost(value as String)
    m.stored += 1
end sub

sub TestBridgeConnection()
    m.pings += 1
end sub
