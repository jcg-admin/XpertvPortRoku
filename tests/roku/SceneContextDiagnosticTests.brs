
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
sub IgnoreField(name as String)
end sub
function EventOwner() as Object
    return m.owner
end function
function EventPayload() as Object
    return m.payload
end function
function Api_ParseOp(payload as Object) as Object
    return payload
end function
function IsValidStr(value as Dynamic) as Boolean
    return Type(value)="String" or Type(value)="roString"
end function
function SafeStr(value as Dynamic) as String
    if value=invalid then return ""
    return value
end function
sub RenewFailed(reason as String)
    print reason
end sub
function BuildVerifiedWatchScope(data as Object, code as String) as String
    return m.nextScope
end function
function CurrentWatchScope() as String
    return m.activeScope
end function
function PendingLegacyWatchMigrationScope(code as String, scope as Dynamic) as Dynamic
    return invalid
end function
sub RetryCachedWatchMigration()
end sub
function v4a26() as Boolean
    return true
end function
function WatchMigrationBinding(previous as Dynamic, scope as Dynamic) as Dynamic
    return invalid
end function
function v4a27() as Object
    return {drmId:"fixture",reserve1:"fixture"}
end function
function v4a21_activeKv() as String
    return "fixture"
end function
function v4a23(data as Object) as Boolean
    m.activeScope=data.watchScope
    return true
end function
sub TryEnterHome()
end sub
sub Focus(value as Boolean)
    m.focusCalls=m.focusCalls+1
end sub
function LabelNode(name as String) as Object
    return m.label
end function
sub FixtureHomeCall(name as String)
    if name="RetirePlaybackContext"
        m.retired=m.retired+1
        RetirePlaybackContext()
    end if
end sub
sub FixtureSettingsCall(name as String, observation as Dynamic)
    if name <> "SetRuntimeDiagnostic" then return
    m.clears++
    m.top={visible:m.visible,FindNode:LabelNode,label:m.label}
    m.ApplyDiagnostic = SetRuntimeDiagnostic
    m.ApplyDiagnostic(observation)
end sub
sub RetireHomeVodNearEndNotice()
end sub
sub RetireCatalogContext()
end sub
sub RetirePinContext()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireCodecWarning()
end sub
sub RetireVodDetailTask()
end sub
sub RetireVodDetailProbe()
end sub
sub RetireEpisodePosterArtwork()
end sub
sub RetireVodDetailPoster()
end sub
sub ClosePlayer(restoreFocus as Boolean)
end sub
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub ResetDiagnosticRenewal(nextScope as String,visible as Boolean)
    m.activeScope="scope-a"
    m.nextScope=nextScope
    m.renewing=true
    m.enteredHome=true
    m.actTask={id:1,IsSameNode:SameNode,UnobserveField:IgnoreField}
    m.regTask=invalid
    m.newSn="synthetic"
    m.newSnToken="synthetic"
    m.setupScreen={}
    m.debugScreen={visible:false}
    m.homeScreen={retired:0,CallFunc:FixtureHomeCall,SetFocus:Focus,focusCalls:0,visible:true,start:false,top:{recentVodErrors:["VOD-002:source_timeout"]},recentVodDiagnosticScope:"scope-a"}
    m.settingsScreen={visible:true,FindNode:LabelNode,CallFunc:FixtureSettingsCall,label:{text:""},clears:0}
    m.top=m.settingsScreen
    ' La observación incluye el error de reproductor y, si existe en la
    ' presentación vigente, el diagnóstico VOD del propietario anterior.
    SetRuntimeDiagnostic({portal:"cached_context",video:"error",recentVod:"VOD-002:source_timeout"})
    m.settingsScreen.visible=visible
    m.top={}
end sub
sub DeliverDiagnosticRenewal()
    OnRenewActive({owner:m.actTask,payload:{userId:"fixture",portalCode:"other"},GetRoSGNode:EventOwner,GetData:EventPayload})
end sub
sub Main()
    m.failures=0
    ResetDiagnosticRenewal("scope-b",true)
    check_value("Settings initially displays owned playback observation",true,Instr(1,m.settingsScreen.label.text,"error indicado")>0)
    DeliverDiagnosticRenewal()
    check_value("Actual renewal installs the new scope","scope-b",m.activeScope)
    check_value("Actual renewal retires the prior context once",1,m.homeScreen.retired)
    check_value("Actual ShowHome keeps overlay and defers Home",true,m.settingsScreen.visible and m.homeResumePending and m.homeScreen.focusCalls=0)
    check_value("Visible Settings no longer displays retired playback observation",true,m.settingsScreen.label.text=BuildSettingsRuntimeText(invalid) and m.settingsScreen.clears=1)

    ResetDiagnosticRenewal("scope-a",true)
    original=m.settingsScreen.label.text
    DeliverDiagnosticRenewal()
    check_value("Same scope renewal keeps actual observation",true,m.homeScreen.retired=0 and m.settingsScreen.clears=0 and m.settingsScreen.label.text=original)
    check_value("Same scope preserves overlay focus",true,m.settingsScreen.visible and m.homeResumePending and m.homeScreen.focusCalls=0)

    ResetDiagnosticRenewal("scope-b",false)
    original=m.settingsScreen.label.text
    DeliverDiagnosticRenewal()
    check_value("Hidden Settings is not mutated by retirement",true,m.homeScreen.retired=1 and m.settingsScreen.clears=0 and m.settingsScreen.label.text=original)
    check_value("Absent visible overlay resumes Home",true,m.homeScreen.start and m.homeScreen.focusCalls=1)

    ResetDiagnosticRenewal("scope-b",false)
    m.settingsScreen=invalid
    DeliverDiagnosticRenewal()
    check_value("Missing Settings does not prevent context retirement",true,m.homeScreen.retired=1 and m.activeScope="scope-b")
    print "FAILURES=";m.failures
end sub
