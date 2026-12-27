sub ObserveFixture(field as String, observer as String)
end sub
sub FocusFixture(focused as Boolean)
    m.focused = focused
end sub
function FixtureScreen() as Object
    return {visible:false,busy:false,start:false,ObserveField:ObserveFixture,SetFocus:FocusFixture}
end function
function FixtureLookup(name as String) as Dynamic
    return m.nodes[name]
end function
function v4a26() as Boolean
    return m.cachedSession
end function
sub RegisterAccount()
    m.activationEntries = m.activationEntries + 1
end sub
sub PlayStartupIntro()
end sub
function IdentityTitle() as String
    return m.fields.title
end function
function IdentityVersion() as String
    return m.fields.major_version + "." + m.fields.minor_version + "." + m.fields.build_version
end function
sub ResetStartup(cached as Boolean)
    m.cachedSession = cached
    m.activationEntries = 0
    m.top = {nodes:{}, FindNode:FixtureLookup, ObserveField:ObserveFixture}
    for each name in ["setupScreen","homeScreen","settingsScreen"]
        m.top.nodes[name] = FixtureScreen()
    end for
end sub
sub Main()
    m.failures = 0
    ResetStartup(false)
    InitScene()
    check_value("Cold startup enters the existing automatic activation once", 1, m.activationEntries)
    FinishIntro()
    check_value("Cold startup waits for activation before showing Home", false, m.top.nodes.homeScreen.visible)
    ResetStartup(true)
    InitScene()
    FinishIntro()
    check_value("Replacing installed sources preserves a reusable session", true, m.top.nodes.homeScreen.visible and m.activationEntries = 0)
    m.top.nodes.homeScreen.start = false
    FinishIntro()
    check_value("Startup completion is consumed once", false, m.top.nodes.homeScreen.start)
    manualSource = {fields:FixtureManifest(),GetTitle:IdentityTitle,GetVersion:IdentityVersion}
    check_value("Settings reports identity from the manually installed manifest", FixtureIdentity(), ReadAppTitleVersionLabel(manualSource))
    print "FAILURES="; m.failures.ToStr()
end sub
