sub OnDisplayMode(event as Object)
    mode = SafeStr(event.GetData())
    if mode <> SafeStr(m.top.displayMode) then return
    if mode = "embedded"
        ClosePlayerMenu()
        m.playerBg.translation = [340, 146]
        m.playerBg.width = 1044
        m.playerBg.height = 588
        if m.videoFrame <> invalid then m.videoFrame.clippingRect = [340, 146, 1044, 588]
        m.video.translation = [340, 146]
        m.video.width = 1044
        m.video.height = 588
        m.osd.visible = false
        m.liveOsd.visible = false
        m.liveStatus.visible = false
        m.spinner.translation = [832, 410]
        if m.playbackStatus <> invalid then m.playbackStatus.translation = [622, 510]
    else
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 1920
        m.playerBg.height = 1080
        if m.videoFrame <> invalid then m.videoFrame.clippingRect = [0, 0, 1920, 1080]
        ApplyScreenFormat()
        m.spinner.translation = [920, 398]
        if m.playbackStatus <> invalid then m.playbackStatus.translation = [720, 590]
    end if
    if m.playbackStatus <> invalid
        menuOwnsForeground = m.osdMode = "vod" and m.menuOpen = true
        showMessage = (not menuOwnsForeground and (mode <> "embedded" or m.playbackStatusIsBusy <> true))
        m.playbackStatus.visible = (showMessage and SafeStr(m.playbackStatus.message) <> "")
    end if
    if m.liveStatus <> invalid and mode <> "embedded"
        m.liveStatus.visible = (SafeStr(m.top.statusMessage) <> "" and (m.playbackStatus = invalid or m.playbackStatus.visible <> true))
    end if
end sub
function ScreenFormats() as Object
    return [
        { name: "Original (Auto)", x: 0,    y: 0,    w: 1920, h: 1080 },
        { name: "Zoom Cine (115%)", x: -144, y: -81,  w: 2208, h: 1242 },
        { name: "Llenar Pantalla (134%)", x: -326, y: -184, w: 2572, h: 1448 },
        { name: "Zoom Máximo (150%)", x: -480, y: -270, w: 2880, h: 1620 },
        { name: "Compacto (92%)", x: 77,   y: 43,   w: 1766, h: 994 }
    ]
end function

sub ApplyScreenFormat()
    if m.video = invalid then return
    if SafeStr(m.top.displayMode) = "embedded" then return
    fmts = ScreenFormats()
    if m.screenModeIdx = invalid or m.screenModeIdx < 0 or m.screenModeIdx >= fmts.Count() then m.screenModeIdx = 0
    f = fmts[m.screenModeIdx]
    if m.videoFrame <> invalid then m.videoFrame.clippingRect = [0, 0, 1920, 1080]
    m.video.translation = [f.x, f.y]
    m.video.width = f.w
    m.video.height = f.h
end sub
