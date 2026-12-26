function FixtureAppInfo() as Object
    return m.appInfo
end function
function FixtureAppTitle() as Dynamic
    return m.fixtureTitle
end function
function FixtureAppVersion() as Dynamic
    return m.fixtureVersion
end function
sub CheckSettingsIdentity(title as Dynamic, version as Dynamic, want as String, description as String)
    m.appInfo = {fixtureTitle:title, fixtureVersion:version, GetTitle:FixtureAppTitle, GetVersion:FixtureAppVersion}
    m.diagnostic = {}
    m.observability = {}
    m.info = {}
    m.avcMark = {}
    m.hevcMark = {}
    m.codec = {}
    m.codec2 = {}
    m.labels = [{},{},{},{}]
    m.bgs = [{},{},{},{}]
    m.status = {}
    m.device = invalid
    label = {}
    settings = {FindNode:FixtureNode, diagnostic:m.diagnostic, observability:m.observability, otherLabel:label}
    PresentSettingsIdentity(label, settings)
    check_value(description, want, label.text)
end sub
sub Main()
    m.failures = 0
    CheckSettingsIdentity("XuperTV", "2.0.56", "XuperTV 2.0.56", "Settings renders manifest title and version")
    CheckSettingsIdentity("", "2.0.56", "Aplicación 2.0.56", "Settings renders the same title fallback")
    CheckSettingsIdentity("XuperTV", invalid, "XuperTV", "Settings omits an unavailable version")
    print "FAILURES="; m.failures
end sub
