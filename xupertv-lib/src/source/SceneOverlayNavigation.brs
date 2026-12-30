' Las pantallas auxiliares no son dueñas del reproductor ni del foco de Home.
function CanOpenSceneOverlay(homeScreen as Dynamic, overlay as Dynamic, other as Dynamic) as Boolean
    if homeScreen = invalid or overlay = invalid then return false
    if not homeScreen.visible or overlay.visible then return false
    if other <> invalid
        if other.visible then return false
    end if
    return true
end function

function SceneOverlayOwnsAction(overlay as Dynamic, event as Dynamic) as Boolean
    if overlay = invalid or event = invalid then return false
    if not overlay.visible then return false
    sender = event.GetRoSGNode()
    if sender = invalid then return false
    return overlay.IsSameNode(sender)
end function

sub ShowOverlayFromHome(homeScreen as Object, overlay as Object)
    homeScreen.halt = true
    overlay.visible = true
    overlay.SetFocus(true)
end sub

sub ReturnFromOverlay(overlay as Object, homeScreen as Object)
    overlay.visible = false
    homeScreen.visible = true
    homeScreen.SetFocus(true)
end sub

function SceneHasVisibleOverlay(first as Dynamic, second as Dynamic) as Boolean
    if first <> invalid
        if first.visible = true then return true
    end if
    if second <> invalid
        if second.visible = true then return true
    end if
    return false
end function

function ResumeDeferredHome(homeScreen as Object, pending as Dynamic) as Boolean
    if pending = true then homeScreen.start = true
    return false
end function
