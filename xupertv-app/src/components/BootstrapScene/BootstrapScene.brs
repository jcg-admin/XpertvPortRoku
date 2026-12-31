sub Init()
    m.top.librarySignalOwner = invalid
    m.libraryRoot = invalid
    m.libraryLoader = invalid
    m.libraryDeadline = invalid
    m.activationDeadline = invalid
    m.libraryActivationObserved = false
    m.libraryStartDispatched = false
    m.libraryRetirementPending = false
    m.retirementDeadline = invalid
    m.bootstrapError = m.top.FindNode("bootstrapError")
    if m.bootstrapError <> invalid then m.bootstrapError.visible = false
    m.libraryPending = true
    m.top.libraryStatus = "loading"
    m.top.bootstrapCode = ""
    if not DeclareEmbeddedResourceScope()
        FinishLibraryStartup(false, "BOOT-009")
        return
    end if
    m.libraryDeadline = m.top.FindNode("libraryDeadline")
    if m.libraryDeadline = invalid or not m.libraryDeadline.ObserveField("fire", "OnLibraryTimeout")
        FinishLibraryStartup(false, "BOOT-001")
        return
    end if

    m.libraryLoader = m.top.CreateChild("ComponentLibrary")
    if m.libraryLoader = invalid or not m.libraryLoader.ObserveField("loadStatus", "OnLibraryLoadStatus")
        FinishLibraryStartup(false, "BOOT-002")
        return
    end if

    m.libraryDeadline.control = "start"
    if not m.libraryPending then return
    m.libraryLoader.uri = "pkg:/lib/xupertv-lib.zip"
end sub

function DeclareEmbeddedResourceScope() as Boolean
    if m.global = invalid then return false
    if m.global.HasField("xprEmbeddedLibrary")
        return m.global.SetField("xprEmbeddedLibrary", true)
    end if
    return m.global.AddFields({xprEmbeddedLibrary: true})
end function

sub OnLibraryLoadStatus(event as Object)
    if m.top.libraryStatus <> "loading" then return
    if not IsPendingLibraryEvent(m.libraryLoader, event) then return
    state = m.libraryLoader.loadStatus
    if state = "ready"
        StartLibraryActivation()
    else if state = "failed"
        FinishLibraryStartup(false, "BOOT-003")
    end if
end sub

sub OnLibraryTimeout(event as Object)
    if m.top.libraryStatus <> "loading" then return
    if not IsPendingLibraryEvent(m.libraryDeadline, event) then return
    FinishLibraryStartup(false, "BOOT-004")
end sub

function IsPendingLibraryEvent(owner as Dynamic, event as Object) as Boolean
    if not m.libraryPending or owner = invalid or event = invalid then return false
    sender = event.GetRoSGNode()
    if sender = invalid then return false
    return owner.IsSameNode(sender)
end function

sub StartLibraryActivation()
    m.top.libraryStatus = "activating"
    RetireLoadDeadline()
    m.libraryLoader.UnobserveField("loadStatus")

    child = m.top.CreateChild("XuperTVLib:LibraryRoot")
    if child = invalid
        FinishLibraryStartup(false, "BOOT-005")
        return
    end if
    m.libraryRoot = child
    m.top.librarySignalOwner = child

    m.activationDeadline = m.top.FindNode("activationDeadline")
    if m.activationDeadline = invalid or not m.activationDeadline.ObserveField("fire", "OnLibraryActivationTimeout")
        FinishLibraryStartup(false, "BOOT-008")
        return
    end if
    if not child.ObserveField("libraryActivationStatus", "OnLibraryActivationStatus")
        FinishLibraryStartup(false, "BOOT-008")
        return
    end if
    m.libraryActivationObserved = true
    m.activationDeadline.control = "start"
    ' Una expiración entregada durante el arranque pudo desprender LibraryRoot.
    if not m.libraryPending then return
    m.libraryStartDispatched = true
    if not child.SetField("libraryStartRequested", true)
        if not m.libraryPending then return
        m.libraryStartDispatched = child.libraryStartRequested = true
        FinishLibraryStartup(false, "BOOT-008")
    end if
end sub

sub OnLibraryActivationStatus(event as Object)
    if m.top.libraryStatus <> "activating" then return
    if not IsPendingLibraryEvent(m.libraryRoot, event) then return
    state = event.GetData()
    if Type(state) <> "String" and Type(state) <> "roString" then return
    if state = "ready"
        FinishLibraryStartup(true, "BOOT-000")
    else if state = "failed"
        FinishLibraryStartup(false, "BOOT-006")
    end if
end sub

sub OnLibraryActivationTimeout(event as Object)
    if m.top.libraryStatus <> "activating" then return
    if not IsPendingLibraryEvent(m.activationDeadline, event) then return
    FinishLibraryStartup(false, "BOOT-007")
end sub

sub RetireLoadDeadline()
    if m.libraryDeadline = invalid then return
    m.libraryDeadline.control = "stop"
    m.libraryDeadline.UnobserveField("fire")
    m.libraryDeadline = invalid
end sub

sub FinishLibraryStartup(isReady as Boolean, code as String)
    if not m.libraryPending then return
    m.libraryPending = false
    loadState = ReadBootstrapLoadState()
    RetireLoadDeadline()
    if m.activationDeadline <> invalid
        m.activationDeadline.control = "stop"
        m.activationDeadline.UnobserveField("fire")
        m.activationDeadline = invalid
    end if
    root = m.libraryRoot
    if root <> invalid and m.libraryActivationObserved then root.UnobserveField("libraryActivationStatus")
    m.libraryActivationObserved = false
    if isReady
        RecordBootstrapOutcome(code, loadState)
        m.top.libraryStatus = "ready"
        return
    end if

    if m.libraryLoader <> invalid and m.top.libraryStatus = "loading"
        m.libraryLoader.UnobserveField("loadStatus")
    end if
    m.top.librarySignalOwner = invalid
    RecordBootstrapOutcome(code, loadState)
    if m.bootstrapError <> invalid
        m.bootstrapError.text = "No se pudo iniciar XuperTV. Vuelve a abrir la aplicación. (" + code + ")"
        m.bootstrapError.visible = true
    end if
    m.top.libraryStatus = "failed"
    if root <> invalid and m.libraryStartDispatched
        BeginLibraryRetirement(root)
    else
        DetachLibraryNodes()
    end if
end sub

sub BeginLibraryRetirement(root as Object)
    ' Una asignación no confirma el retiro. Mantener la raíz oculta hasta
    ' que su propio callback confirme la cancelación de los dueños.
    root.visible = false
    m.libraryRetirementPending = true
    observed = root.ObserveField("libraryActivationStatus", "OnLibraryRetirementStatus")
    requested = root.SetField("libraryStartRequested", false)
    if not m.libraryRetirementPending then return
    if root.libraryActivationStatus = "retired"
        FinishLibraryRetirement(true)
        return
    end if
    if not observed or not requested
        FinishLibraryRetirement(false)
        return
    end if
    m.retirementDeadline = m.top.FindNode("retirementDeadline")
    if m.retirementDeadline = invalid or not m.retirementDeadline.ObserveField("fire", "OnLibraryRetirementTimeout")
        FinishLibraryRetirement(false)
        return
    end if
    m.retirementDeadline.control = "start"
end sub

sub OnLibraryRetirementStatus(event as Object)
    if not m.libraryRetirementPending or m.libraryRoot = invalid or event = invalid then return
    sender = event.GetRoSGNode()
    if sender = invalid or not m.libraryRoot.IsSameNode(sender) then return
    state = event.GetData()
    if Type(state) <> "String" and Type(state) <> "roString" then return
    if state <> "retired" or m.libraryRoot.libraryActivationStatus <> "retired" then return
    FinishLibraryRetirement(true)
end sub

sub OnLibraryRetirementTimeout(event as Object)
    if not m.libraryRetirementPending or m.retirementDeadline = invalid or event = invalid then return
    sender = event.GetRoSGNode()
    if sender = invalid or not m.retirementDeadline.IsSameNode(sender) then return
    FinishLibraryRetirement(false)
end sub

sub FinishLibraryRetirement(confirmed as Boolean)
    if not m.libraryRetirementPending then return
    m.libraryRetirementPending = false
    if m.libraryRoot <> invalid then m.libraryRoot.UnobserveField("libraryActivationStatus")
    if m.retirementDeadline <> invalid
        m.retirementDeadline.control = "stop"
        m.retirementDeadline.UnobserveField("fire")
        m.retirementDeadline = invalid
    end if
    ' Sin confirmación, no desprender una raíz cuyo trabajo podría continuar.
    if confirmed then DetachLibraryNodes()
end sub

sub DetachLibraryNodes()
    root = m.libraryRoot
    m.libraryRoot = invalid
    if root <> invalid then m.top.RemoveChild(root)
    loader = m.libraryLoader
    m.libraryLoader = invalid
    if loader <> invalid then m.top.RemoveChild(loader)
end sub

function ReadBootstrapLoadState() as String
    if m.libraryLoader = invalid then return "none"
    state = m.libraryLoader.loadStatus
    if Type(state) <> "String" and Type(state) <> "roString" then return "unknown"
    if state = "none" or state = "loading" or state = "ready" or state = "failed" then return state
    return "unknown"
end function

sub RecordBootstrapOutcome(code as String, loadState as String)
    m.top.bootstrapCode = code
    print "[XPR_BOOTSTRAP] code=" + code + " load=" + loadState
end sub
