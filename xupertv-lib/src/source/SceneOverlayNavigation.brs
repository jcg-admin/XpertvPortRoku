' Las pantallas auxiliares no son dueñas del reproductor ni del foco de Home.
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
