function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function CanPresentVodRetainedPause(contentId as String, seriesId as String) as Boolean
    return m.admitted and contentId = "movie" and seriesId = "" and m.video.state = "paused"
end function
function ModeData() as String
    return m.mode
end function
function ClosePlayerMenu() as Boolean
    return true
end function
sub RefreshPlaybackForeground()
end sub
function CreateSurface(kind as String) as Object
    n = {}
    m.children.Push(n)
    return n
end function
sub Main()
    m.failures = 0
    m.admitted = true
    m.top = {displayMode:"fullscreen",vodContentId:"movie",vodSeriesContentId:""}
    m.playerBg = {translation:[0,0],width:1920,height:1080}
    m.video = {state:"paused",content:{identity:"current"},control:"pause",position:81}
    m.videoFrame = {}
    m.osd = {visible:true}
    m.vodControlIndex = 2
    m.vodControlHighlight = {visible:true}
    m.liveOsd = {visible:true}
    m.spinner = {visible:true,control:"start",spinnerSize:80}
    m.playbackStatus = {visible:true}
    m.screenModeIdx = 4
    rejected = PresentVodRetainedViewport("other","")
    check_value("Wrong title cannot change the viewport", true,rejected = invalid and m.top.displayMode = "fullscreen")
    rect = PresentVodRetainedViewport("movie","")
    check_value("Confirmed same Video receives a native 16:9 mini viewport", true,rect <> invalid and m.top.displayMode = "vod-mini" and m.video.width = 832 and m.video.height = 468 and m.video.translation[0] = 936 and m.video.translation[1] = 104 and m.videoFrame.clippingRect[2] = 832 and m.playerBg.width = 832 and m.playerBg.height = 468 and rect[0] = 936 and rect[1] = 104 and rect[2] = 832 and rect[3] = 468)
    check_value("Presenting mini does not touch source, position, or transport", true,m.video.content.identity = "current" and m.video.position = 81 and m.video.control = "pause")
    check_value("Mini retains no fullscreen OSD or spinner", true, not m.osd.visible and not m.liveOsd.visible and not m.spinner.visible and not m.playbackStatus.visible)
    check_value("Mini retires fullscreen focus ownership", true, m.vodControlIndex = invalid and not m.vodControlHighlight.visible)
    OnDisplayMode({mode:"fullscreen",GetData:ModeData})
    check_value("Late fullscreen notice cannot move mini", 832,m.video.width)
    check_value("Restore recovers configured fullscreen zoom before resume", true,RestoreVodRetainedViewport("movie","") and m.top.displayMode = "fullscreen" and m.video.width = 1766 and m.video.height = 994 and m.videoFrame.clippingRect[2] = 1920 and m.video.control = "pause")
    OnDisplayMode({mode:"vod-mini",GetData:ModeData})
    check_value("Late mini notice cannot move restored renderer",1766,m.video.width)
    m.admitted = false
    check_value("Revoked owner cannot create a mini preview", true, PresentVodRetainedViewport("movie","") = invalid and m.top.displayMode = "fullscreen")
    detail = {children:[],CreateChild:CreateSurface}
    RenderVodMiniBackdrop(detail,rect)
    opaqueArea = 0
    clear = true
    for each n in detail.children
        x = n.translation[0] : y = n.translation[1]
        opaqueArea += n.width * n.height
        if x < 1768 and x+n.width > 936 and y < 572 and y+n.height > 104 then clear = false
    end for
    check_value("Detail aperture does not cover paused native viewport", true, detail.children.Count() = 4 and clear and opaqueArea = 1920*1080-832*468)
    print "FAILURES=";m.failures
end sub
