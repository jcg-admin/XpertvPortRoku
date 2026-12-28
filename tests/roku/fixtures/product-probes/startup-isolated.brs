function ObserveUnused(field as String, handler as String) as Boolean
    return true
end function

sub FocusStub(value as Boolean)
    m.focused = value
end sub

function ScreenStub() as Object
    return {visible: false, busy: false, status: "", focused: false, start: false, ObserveField: ObserveUnused, SetFocus: FocusStub}
end function

function ScreenLookup(name as String) as Dynamic
    return m.nodes[name]
end function

function v4a26() as Boolean
    return m.hasAccount
end function

function v4a27() as Object
    return {}
end function

function v4a34() as String
    return "fixture"
end function

function Api_OpTask(op as String, args as Dynamic) as Dynamic
    m.portalCalls = m.portalCalls + 1
    m.lastOp = op
    return {control: "STOP", ObserveField: ObserveUnused}
end function

sub CheckOtaKit(forceRenew as Boolean)
    m.otaCalls = m.otaCalls + 1
    m.otaForce = forceRenew
end sub

sub ResetFixture(hasAccount as Boolean)
    m.hasAccount = hasAccount
    m.portalCalls = 0
    m.lastOp = ""
    m.otaCalls = 0
    m.otaForce = invalid
    m.regTask = invalid
    m.top = {FindNode: ScreenLookup, ObserveField: ObserveUnused, nodes: {}}
    for each name in ["setupScreen","homeScreen","debugScreen","settingsScreen"]
        m.top.nodes[name] = ScreenStub()
    end for
end sub

sub CheckStartup(label as String, ok as Boolean)
    if ok
        print "PASS "; label
    else
        print "FAIL "; label
    end if
end sub

sub main()
    ResetFixture(true)
    init()
    CheckStartup("account-init", m.authDone and m.setupScreen.visible and not m.setupScreen.busy and not m.homeScreen.visible and m.portalCalls = 0)
    CheckStartup("account-ota-boundary", m.otaCalls = 1 and m.otaForce = false)
    OnIntroTimeout(invalid)
    CheckStartup("account-home", m.enteredHome and not m.setupScreen.visible and m.homeScreen.visible and m.homeScreen.focused and m.homeScreen.start)
    m.homeScreen.start = false
    OnIntroTimeout(invalid)
    TryEnterHome()
    CheckStartup("account-home-once", not m.homeScreen.start)

    ResetFixture(false)
    init()
    CheckStartup("no-account-init", not m.authDone and m.setupScreen.visible and m.setupScreen.busy and not m.homeScreen.visible and m.setupScreen.focused)
    CheckStartup("no-account-registration-boundary", m.portalCalls = 1 and m.lastOp = "snToken" and m.regTask.control = "RUN")
    CheckStartup("no-account-ota-boundary", m.otaCalls = 1 and m.otaForce = false)
    OnIntroTimeout(invalid)
    CheckStartup("no-account-waits", not m.enteredHome and not m.homeScreen.visible and not m.homeScreen.start)
end sub
