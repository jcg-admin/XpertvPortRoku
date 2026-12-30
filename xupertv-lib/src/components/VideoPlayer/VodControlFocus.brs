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
        if key <> "up" and key <> "down" then return false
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
    m.vodControlHighlight.translation = target.translation
    m.vodControlHighlight.width = target.width
    m.vodControlHighlight.height = target.height
    m.vodControlHighlight.visible = true
    ShowOSD()
    return true
end function
