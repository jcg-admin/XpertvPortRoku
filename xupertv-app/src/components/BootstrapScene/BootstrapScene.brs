sub Init()
    m.top.librarySignalOwner = invalid
    m.bootstrapError = m.top.FindNode("bootstrapError")
    if m.bootstrapError <> invalid then m.bootstrapError.visible = false
    m.libraryPending = true
    m.top.libraryStatus = "loading"
    m.top.bootstrapCode = ""
    m.libraryDeadline = m.top.FindNode("libraryDeadline")
    if m.libraryDeadline = invalid or not m.libraryDeadline.ObserveField("fire", "OnLibraryTimeout")
        FinishLibraryLoad(false, "BOOT-001")
        return
    end if

    m.libraryLoader = m.top.CreateChild("ComponentLibrary")
    if m.libraryLoader = invalid or not m.libraryLoader.ObserveField("loadStatus", "OnLibraryLoadStatus")
        FinishLibraryLoad(false, "BOOT-002")
        return
    end if

    m.libraryLoader.uri = "pkg:/lib/xupertv-lib.zip"
    if m.libraryPending then m.libraryDeadline.control = "start"
end sub

sub OnLibraryLoadStatus(event as Object)
    if not IsPendingLibraryEvent(m.libraryLoader, event) then return
    state = m.libraryLoader.loadStatus
    if state = "ready"
        FinishLibraryLoad(true, "BOOT-000")
    else if state = "failed"
        FinishLibraryLoad(false, "BOOT-003")
    end if
end sub

sub OnLibraryTimeout(event as Object)
    if not IsPendingLibraryEvent(m.libraryDeadline, event) then return
    FinishLibraryLoad(false, "BOOT-004")
end sub

function IsPendingLibraryEvent(owner as Dynamic, event as Object) as Boolean
    if not m.libraryPending or owner = invalid or event = invalid then return false
    sender = event.GetRoSGNode()
    if sender = invalid then return false
    return owner.IsSameNode(sender)
end function

sub FinishLibraryLoad(isReady as Boolean, code as String)
    if not m.libraryPending then return

    loadState = ReadBootstrapLoadState()
    m.libraryPending = false
    if m.libraryDeadline <> invalid
        m.libraryDeadline.control = "stop"
        m.libraryDeadline.UnobserveField("fire")
    end if
    if m.libraryLoader <> invalid then m.libraryLoader.UnobserveField("loadStatus")

    if isReady
        child = m.top.CreateChild("XuperTVLib:LibraryRoot")
        if child <> invalid
            m.top.librarySignalOwner = child
            admitted = child.CallFunc("ActivateLibraryUi")
            if Type(admitted) = "Boolean" and admitted = true
                RecordBootstrapOutcome(code, loadState)
                m.top.libraryStatus = "ready"
                return
            end if
            m.top.librarySignalOwner = invalid
            m.top.RemoveChild(child)
            code = "BOOT-006"
        else
            code = "BOOT-005"
        end if
    end if
    m.top.librarySignalOwner = invalid
    loader = m.libraryLoader
    m.libraryLoader = invalid
    if loader <> invalid then m.top.RemoveChild(loader)
    RecordBootstrapOutcome(code, loadState)
    if m.bootstrapError <> invalid
        m.bootstrapError.text = "No se pudo iniciar XuperTV. Vuelve a abrir la aplicación. (" + code + ")"
        m.bootstrapError.visible = true
    end if
    m.top.libraryStatus = "failed"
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
