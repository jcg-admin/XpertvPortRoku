function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function HasPref(key as String) as Boolean
    return m.present
end function
function ReadPref(key as String) as String
    return m.value
end function
function FakeRegistry(section as String) as Dynamic
    if not m.available then return invalid
    return {exists: HasPref, Read: ReadPref, present: m.present, value: m.value}
end function
sub IgnoreField(field as String, handler as String)
end sub
function FakeDialog(kind as String) as Object
    return {ObserveField: IgnoreField}
end function
function FakeScene() as Object
    return {}
end function
sub Scenario(id as String, available as Boolean, present as Boolean, value as String, expected as String)
    m.available = available
    m.present = present
    m.value = value
    check_value(id + " runtime host", expected, PcBridge_LoadHost())
    OpenBridgeDialog()
    display = expected
    if display = "" then display = PcBridge_DefaultHost()
    check_value(id + " settings field", display, m.bridgeDlg.text)
end sub
sub Main()
    m.failures = 0
    m.top = {GetScene:FakeScene}
    Scenario("missing_registry", false, false, "", "")
    Scenario("first_install", true, false, "", "")
    Scenario("blank_preference", true, true, "  ", "")
    Scenario("off_preference", true, true, " OfF ", "")
    Scenario("explicit_host", true, true, "  bridge.invalid:8787  ", "bridge.invalid:8787")
    Scenario("explicit_example", true, true, PcBridge_DefaultHost(), PcBridge_DefaultHost())
    print "FAILURES="; m.failures
end sub
