function HandleVodControlKey(key as String) as Boolean
    ' La tecla física Play/Pausa y los atajos de transporte conservan su ruta.
    if key <> "up" and key <> "down" and key <> "left" and key <> "right" and key <> "OK" and key <> "back" then return false
    if m.osdMode <> "vod" or m.top.displayMode <> "fullscreen" or m.menuOpen = true then return false
    if m.video = invalid or m.osd = invalid then return false
    if m.video.content = invalid or m.vodSourceInstalled <> true then return false
    if m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return false
    buffering = m.video.state = "buffering"
    if not buffering and m.video.state <> "playing" and m.video.state <> "paused" then return false
    if key = "back" and m.osd.visible = true
        ' Back cierra sólo los controles visibles, no la reproducción.
        RetireOsdTimer()
        m.vodControlIndex = invalid
        if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
        m.osd.visible = false
        return true
    end if
    if m.vodControlHighlight = invalid then m.vodControlHighlight = m.top.FindNode("vodControlHighlight")
    if m.vodControlHighlight = invalid then return false
    active = m.osd.visible = true and m.vodControlHighlight.visible = true and m.vodControlIndex <> invalid
    if buffering
        if not active and key <> "up" and key <> "down" and key <> "OK" then return false
        ' La espera sólo admite navegación hacia Opciones. Si quedó enfocado
        ' un transporte de la reproducción anterior, no ejecutarlo.
        if active and m.vodControlIndex = 3 and key = "OK"
            m.vodControlIndex = invalid
            m.vodControlHighlight.visible = false
            return OpenPlayerMenu("vod")
        end if
        m.vodControlIndex = 3
        m.vodControlReturnIndex = 1
    else if not active
        if key <> "up" and key <> "down" and key <> "OK" then return false
        m.vodControlIndex = 1
        m.vodControlReturnIndex = 1
    else if key = "down"
        ' Opciones ocupa la fila inferior; no efectuar transporte al navegar.
        if m.vodControlIndex < 3
            m.vodControlReturnIndex = m.vodControlIndex
            m.vodControlIndex = 3
        end if
    else if key = "up"
        if m.vodControlIndex = 3
            previous = m.vodControlReturnIndex
            if previous = invalid or previous < 0 or previous > 2 then previous = 1
            m.vodControlIndex = previous
        end if
    else if key = "left"
        if m.vodControlIndex > 0 then m.vodControlIndex--
    else if key = "right"
        if m.vodControlIndex < 3
            if m.vodControlIndex = 2 then m.vodControlReturnIndex = 2
            m.vodControlIndex++
        end if
    else if key = "OK"
        if m.vodControlIndex = 3
            m.vodControlIndex = invalid
            m.vodControlHighlight.visible = false
            return OpenPlayerMenu("vod")
        end if
        commands = ["seekback", "playpause", "seekfwd"]
        m.top.transport = commands[m.vodControlIndex]
    end if
    controls = ["vodSeekBackHint", "vodPlayPauseHint", "vodSeekForwardHint", "vodOptionsHint"]
    target = m.top.FindNode(controls[m.vodControlIndex])
    if target = invalid then return false
    left = target.translation[0]
    top = target.translation[1]
    right = left + target.width
    bottom = top + target.height
    iconIds = ["vodSeekBackIcon","vodPlayRing","vodSeekForwardIcon","vodOptionsIcon"]
    ' El icono y el texto forman una sola acción y un solo foco.
    icon = m.top.FindNode(iconIds[m.vodControlIndex])
    if icon <> invalid
        if icon.translation[0] < left then left = icon.translation[0]
        if icon.translation[1] < top then top = icon.translation[1]
        if icon.translation[0] + icon.width > right then right = icon.translation[0] + icon.width
        if icon.translation[1] + icon.height > bottom then bottom = icon.translation[1] + icon.height
    end if
    m.vodControlHighlight.translation = [left - 4, top - 4]
    m.vodControlHighlight.frameWidth = right - left + 8
    m.vodControlHighlight.frameHeight = bottom - top + 8
    m.vodControlHighlight.visible = true
    ShowOSD()
    return true
end function
