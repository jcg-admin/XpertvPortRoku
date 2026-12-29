sub Init()
    m.top.librarySignalOwner = invalid
    m.bootstrapError = m.top.FindNode("bootstrapError")
    if m.bootstrapError <> invalid then m.bootstrapError.visible = false
    m.libraryPending = true
    m.top.libraryStatus = "loading"
    m.libraryDeadline = m.top.FindNode("libraryDeadline")
    if m.libraryDeadline = invalid or not m.libraryDeadline.ObserveField("fire", "OnLibraryTimeout")
        FinishLibraryLoad(false)
        return
    end if

    m.libraryLoader = m.top.CreateChild("ComponentLibrary")
    if m.libraryLoader = invalid or not m.libraryLoader.ObserveField("loadStatus", "OnLibraryLoadStatus")
        FinishLibraryLoad(false)
        return
    end if

    m.libraryLoader.uri = "pkg:/lib/xupertv-lib.zip"
    if m.libraryPending then m.libraryDeadline.control = "start"
end sub

sub OnLibraryLoadStatus()
    if not m.libraryPending then return
    state = m.libraryLoader.loadStatus
    if state = "ready"
        FinishLibraryLoad(true)
    else if state = "failed"
        FinishLibraryLoad(false)
    end if
end sub

sub OnLibraryTimeout()
    FinishLibraryLoad(false)
end sub

sub FinishLibraryLoad(isReady as Boolean)
    if not m.libraryPending then return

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
                m.top.libraryStatus = "ready"
                return
            end if
            m.top.librarySignalOwner = invalid
            m.top.RemoveChild(child)
        end if
    end if
    m.top.librarySignalOwner = invalid
    loader = m.libraryLoader
    m.libraryLoader = invalid
    if loader <> invalid then m.top.RemoveChild(loader)
    if m.bootstrapError <> invalid
        m.bootstrapError.text = "No se pudo iniciar XuperTV. Vuelve a abrir la aplicación."
        m.bootstrapError.visible = true
    end if
    m.top.libraryStatus = "failed"
end sub
