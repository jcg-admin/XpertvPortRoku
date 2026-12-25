
function PcBridge_LoadHost() as String
    return ""
end function
function PcBridge_DefaultHost() as String
    return "example.invalid:8787"
end function
function SafeStr(s as Dynamic) as String
    if s = invalid then return ""
    return s.ToStr()
end function
sub PcBridge_SaveHost(s as String)
    m.saves = m.saves + 1
    m.saved = s
end sub
sub TestBridgeConnection()
    m.pings = m.pings + 1
end sub
sub RefreshBridgeLabel()
end sub
sub CloseBridgeDlg(d as Object)
    m.closed = m.closed + 1
end sub
function SameNode(n as Object) as Boolean
    return true
end function
sub Ignore(field as String, callback as String)
end sub
function FakeDialog() as Object
    return { ObserveField:Ignore, isSameNode:SameNode }
end function
function FakeScene() as Object
    return {}
end function
function FakeNode() as Object
    return m.dialog
end function
function FakeButton() as Integer
    return m.button
end function
sub Verify(label as String, expected as Dynamic, actual as Dynamic)
    if expected = actual
        print "PASS "; label
    else
        print "FAIL "; label; " expected=";expected;" actual=";actual
        m.failures = m.failures + 1
    end if
end sub
sub Start()
    m.saves = 0
    m.pings = 0
    m.saved = "unchanged"
    m.closed = 0
    OpenBridgeDialog()
end sub
sub Press(button as Integer)
    event = {GetRoSGNode:FakeNode, GetData:FakeButton, dialog:m.bridgeDlg, button:button}
    OnBridgeDlgButton(event)
end sub
sub Main()
    m.top = {GetScene:FakeScene}
    m.status = {}
    m.failures = 0
    Start()
    Verify("blank field", "", m.bridgeDlg.text)
    Verify("example only in help", true, Instr(1,m.bridgeDlg.message[0],"example.invalid:8787") > 0)
    Press(0)
    Verify("untouched save no mutation",0,m.saves)
    Verify("untouched save no ping",0,m.pings)
    Verify("untouched save closes dialog",1,m.closed)
    Start()
    m.bridgeDlg.text = "   "
    Press(0)
    Verify("white space no mutation",0,m.saves)
    Verify("white space no ping",0,m.pings)
    Start()
    Press(1)
    Verify("disable mutates once",1,m.saves)
    Verify("disable preserves off","off",m.saved)
    Verify("disable no ping",0,m.pings)
    Start()
    m.bridgeDlg.text = " bridge.invalid:8787 "
    Press(0)
    Verify("explicit host mutates once",1,m.saves)
    Verify("explicit host trimmed","bridge.invalid:8787",m.saved)
    Verify("explicit host pings once",1,m.pings)
    print "FAILURES=";m.failures
end sub
