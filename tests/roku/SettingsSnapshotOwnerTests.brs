sub Main()
    m.failures = 0
    m.diagnostic = {text:""}
    m.observability = {text:""}
    m.top = {FindNode:FixtureNode, diagnostic:m.diagnostic, observability:m.observability, otherLabel:{}, visible:true}
    m.info = {}
    m.avcMark = {}
    m.hevcMark = {}
    m.codec = {}
    m.codec2 = {}
    m.labels = [{},{},{},{}]
    m.bgs = [{},{},{},{}]
    m.status = {}
    m.device = {GetInternetStatus:FixtureInternetStatus, GetLinkStatus:FixtureLinkStatus, GetDisplayMode:FixtureDisplayMode, online:true}
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    previous = m.diagnostic.text
    check_value("Opening Settings shows only Roku cached state", "Internet (estado guardado por Roku): con conexión.", previous)
    m.top.visible = false
    OnSettingsShown({GetData:FixtureVisibility,shown:false})
    m.status.text = "preserved"
    m.device.online = false
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Queued show after close cannot repaint a hidden snapshot", previous, m.diagnostic.text)
    check_value("Queued show after close cannot clear status", "preserved", m.status.text)
    m.top.visible = true
    OnSettingsShown({GetData:FixtureVisibility,shown:true})
    check_value("Real reopen refreshes cached state", "Internet (estado guardado por Roku): sin conexión.", m.diagnostic.text)
    print "FAILURES=";m.failures
end sub
