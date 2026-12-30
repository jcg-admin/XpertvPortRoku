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
    else
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 1920
        m.playerBg.height = 1080
        if m.videoFrame <> invalid then m.videoFrame.clippingRect = [0, 0, 1920, 1080]
        ApplyScreenFormat()
    end if
    ' El viewport visible, no el Video ampliado por zoom, posee la geometría.
    if m.spinner <> invalid
        size = m.spinner.spinnerSize
        if size = invalid or size <= 0 then size = 80
        origin = m.playerBg.translation
        centerX = origin[0] + m.playerBg.width / 2
        centerY = origin[1] + m.playerBg.height / 2
        m.spinner.translation = [centerX - size / 2, centerY - size / 2]
        m.spinner.clippingRect = [0, 0, size, size]
        if m.playbackStatus <> invalid
            m.playbackStatus.translation = [centerX - 240, centerY + size / 2 + 24]
        end if
    end if
    RefreshPlaybackForeground()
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
