function HandleVodControlKey(key as String) as Boolean
    ' La tecla física Play/Pausa y los atajos de transporte conservan su ruta.
    if key <> "up" and key <> "down" and key <> "left" and key <> "right" and key <> "OK" and key <> "back" then return false
    if m.osdMode <> "vod" or m.top.displayMode <> "fullscreen" or m.menuOpen = true then return false
    if m.video = invalid or m.osd = invalid then return false
    if m.video.content = invalid or m.vodSourceInstalled <> true or (m.video.state <> "playing" and m.video.state <> "paused") then return false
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
    if not active
        if key <> "up" and key <> "down" and key <> "OK" then return false
        m.vodControlIndex = 1
    else if key = "left"
        if m.vodControlIndex > 0 then m.vodControlIndex--
    else if key = "right"
        if m.vodControlIndex < 3 then m.vodControlIndex++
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
    if m.vodControlIndex = 1
        ' El icono de Play/Pausa y su texto formulan una sola acción.
        icon = m.top.FindNode("vodPlayRing")
        if icon <> invalid
            if icon.translation[0] < left then left = icon.translation[0]
            if icon.translation[1] < top then top = icon.translation[1]
            if icon.translation[0] + icon.width > right then right = icon.translation[0] + icon.width
            if icon.translation[1] + icon.height > bottom then bottom = icon.translation[1] + icon.height
        end if
    end if
    m.vodControlHighlight.translation = [left - 4, top - 4]
    m.vodControlHighlight.frameWidth = right - left + 8
    m.vodControlHighlight.frameHeight = bottom - top + 8
    m.vodControlHighlight.visible = true
    ShowOSD()
    return true
end function
