function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function FindPlayer(id as String) as Object
    return m.player
end function
function ReadRecentDiagnostic(name as String) as Dynamic
    if name = "GetRecentLiveDiagnostic" then return m.recentLive
    m.reads += 1
    return m.recent
end function
function FindRuntimeLabel(id as String) as Object
    return m.label
end function
function SameRuntimeNode(node as Object) as Boolean
    return m.id = node.id
end function
function RuntimeSender() as Object
    return m.sender
end function
function RuntimeAction() as String
    return "runtimeDiagnosticRefresh"
end function
function RecordRuntimeCall(name as String, observation as Dynamic) as Dynamic
    m.calls += 1
    m.observation = observation
    return invalid
end function
sub Main()
    m.failures = 0
    observations = BuildSettingsRuntimeSnapshot(false,false,false,true,invalid)
    check_value("Cached provider context is not actual availability", "cached_context",observations.portal)
    check_value("Absent Video observation remains unknown", "unobserved",observations.video)
    check_value("Renewal in progress is process state, not health", "renewing",BuildSettingsRuntimeSnapshot(true,true,false,true,invalid).portal)
    check_value("Rejected renewal state remains distinct", "blocked",BuildSettingsRuntimeSnapshot(false,true,true,true,invalid).portal)
    check_value("Pending renewal is distinct from ongoing work", "required",BuildSettingsRuntimeSnapshot(false,true,false,true,invalid).portal)
    check_value("Unknown technical context does not claim failure", "unobserved",BuildSettingsRuntimeSnapshot(invalid,invalid,invalid,invalid,invalid).portal)
    player = {visible:true,state:"playing",requestGeneration:3,stateGeneration:3}
    check_value("Current visible Video component reports its declared state", "playing",BuildSettingsRuntimeSnapshot(false,false,false,true,player).video)
    player.stateGeneration = 2
    check_value("Retired generation cannot report playing", "unobserved",BuildSettingsRuntimeSnapshot(false,false,false,true,player).video)
    player.stateGeneration = 3
    player.visible = false
    check_value("Hidden Video cannot report active playback", "unobserved",BuildSettingsRuntimeSnapshot(false,false,false,true,player).video)
    player.visible = true
    player.state = "https://fixture.invalid/private-token"
    check_value("Unknown Video state never exposes arbitrary input", "unobserved",BuildSettingsRuntimeSnapshot(false,false,false,true,player).video)
    text = BuildSettingsRuntimeText({portal:"cached_context",video:"buffering"})
    check_value("Labels distinguish provider context and video component state", true,Instr(1,text,"guardado")>0 and Instr(1,text,"búfer")>0)
    check_value("CDN is explicitly unobserved", true,Instr(1,text,"CDN: Sin observación directa")>0)
    text = BuildSettingsRuntimeText({portal:"private-token",video:"private-token"})
    check_value("UI whitelist rejects forged diagnostic strings",true,Instr(1,text,"private-token")=0 and Instr(1,text,"Sin observación")>0)
    m.top={visible:true,FindNode:FindRuntimeLabel,label:{}}
    SetRuntimeDiagnostic({portal:"renewing",video:"unobserved"})
    check_value("Visible Settings displays only trusted stage projection",true,Instr(1,m.top.label.text,"renovación en curso")>0)
    m.top.visible=false
    SetRuntimeDiagnostic({portal:"blocked"})
    check_value("Hidden projection is ignored",true,Instr(1,m.top.label.text,"renovación en curso")>0)
    m.top={deferLibraryActivation:false}
    m.renewing=false : m.portalRenewalRequired=true : m.portalRenewalBlocked=false : m.authDone=true
    m.homeScreen={FindNode:FindPlayer,player:player,CallFunc:ReadRecentDiagnostic,reads:0,recent:"VOD-002:source_timeout",recentLive:"LIVE-003"}
    m.settingsScreen={id:1,visible:true,IsSameNode:SameRuntimeNode,CallFunc:RecordRuntimeCall,calls:0}
    OnSettingsAction({sender:{id:2},GetRoSGNode:RuntimeSender,GetData:RuntimeAction})
    check_value("Foreign Settings sender cannot request observation",0,m.settingsScreen.calls)
    OnSettingsAction({sender:{id:1},GetRoSGNode:RuntimeSender,GetData:RuntimeAction})
    check_value("Current owner collects actual stage flags and returns one snapshot",true,m.settingsScreen.calls=1 and m.settingsScreen.observation.portal="required" and m.settingsScreen.observation.video="unobserved")
    m.settingsScreen.visible=false
    OnSettingsAction({sender:{id:1},GetRoSGNode:RuntimeSender,GetData:RuntimeAction})
    check_value("Stale hidden owner cannot collect runtime observation",1,m.settingsScreen.calls)
    check_value("Foreign and hidden Settings cannot collect recent history",1,m.homeScreen.reads)
    check_value("Current owner obtains recent VOD stage", "VOD-002:source_timeout", m.settingsScreen.observation.recentVod)
    text = BuildSettingsRuntimeText({portal:"cached_context",video:"unobserved",recentVod:"VOD-002:source_timeout"})
    check_value("A recent VOD source timeout is not a current outage",true,Instr(1,text,"Último VOD")>0 and Instr(1,text,"fuente")>0)
    text = BuildSettingsRuntimeText({portal:"cached_context",video:"unobserved",recentVod:"https://fixture.invalid/private-token"})
    check_value("Forged recent value is not displayed and absence is explicit",true,Instr(1,text,"private-token")=0 and Instr(1,text,"Último VOD")>0 and Instr(1,text,"sin observación")>0)
    limits = BuildSettingsConnectionPresentation(true,true).limitsText
    check_value("Limits distinguish network probes from local stage observations",true,Instr(1,limits,"DNS")>0 and Instr(1,limits,"HTTP")>0 and Instr(1,limits,"CDN")>0 and Instr(1,limits,"PortalCore")=0 and Instr(1,limits,"Reproductor.")=0)
    if CheckRecentLiveDiagnostic() then
        check_value("Current Settings owner obtains recent Live result", "LIVE-003", m.settingsScreen.observation.recentLive)
        text = BuildSettingsRuntimeText(m.settingsScreen.observation)
        check_value("Prior Live terminal result is explicitly historical", true, Instr(1,text,"Último Live (observación previa)")>0 and Instr(1,text,"fallo terminal")>0)
        text = BuildSettingsRuntimeText({recentLive:"https://fixture.invalid/private-token"})
        check_value("Unknown Live diagnostic cannot reveal private values", true, Instr(1,text,"private-token")=0 and Instr(1,text,"Último Live (observación previa): sin observación")>0)
    end if
    print "FAILURES=";m.failures
end sub
