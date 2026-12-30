sub SetPlaybackError(code as String, detail as String, choice as Integer)
    ApplyPlaybackErrorView(m.top, code, detail, choice)
end sub

sub ApplyPlaybackErrorView(root as Object, code as String, detail as String, choice as Integer)
    ' Ningún dato arbitrario de la sesión se copia en las etiquetas.
    if code <> "VOD-001" and code <> "VOD-002" and code <> "VOD-003" and code <> "VOD-004" and code <> "VOD-005"
        code = "VOD-002"
    end if
    help = Help_Get(code, detail)
    root.FindNode("errorCode").text = help.code
    root.FindNode("errorTitle").text = help.title
    root.FindNode("errorDescription").text = help.description
    root.FindNode("errorCause").text = help.cause
    root.FindNode("errorAction").text = help.action
    retryFill = root.FindNode("retryFill")
    backFill = root.FindNode("backFill")
    retryFill.color = "0x174D76FF"
    backFill.color = "0x101F38FF"
    root.FindNode("retryFocus").visible = choice <> 1
    root.FindNode("backFocus").visible = choice = 1
    if choice = 1
        retryFill.color = "0x101F38FF"
        backFill.color = "0x174D76FF"
    end if
end sub
