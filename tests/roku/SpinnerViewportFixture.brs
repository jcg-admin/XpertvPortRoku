function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ModeData() as String
    return m.mode
end function
function ClosePlayerMenu() as Boolean
    return true
end function
sub RefreshPlaybackForeground()
end sub
function IsCentered(view as Object, spinner as Object) as Boolean
    return spinner.translation[0] + 40 = view.translation[0] + view.width / 2 and spinner.translation[1] + 40 = view.translation[1] + view.height / 2
end function
sub Main()
    m.failures = 0
    m.top = {displayMode:"embedded"}
    m.playerBg = {}
    m.video = {}
    m.videoFrame = {}
    m.osd = {}
    m.liveOsd = {}
    m.spinner = {spinnerSize:80}
    m.playbackStatus = {}
    OnDisplayMode({mode:"embedded",GetData:ModeData})
    check_value("Embedded spinner centered in its viewport", true, IsCentered(m.playerBg,m.spinner))
    check_value("Embedded status leaves separation", true, m.playbackStatus.translation[1] >= m.spinner.translation[1]+104)
    m.top.displayMode = "fullscreen"
    m.screenModeIdx = 4
    OnDisplayMode({mode:"fullscreen",GetData:ModeData})
    check_value("Fullscreen spinner centered in visible viewport not resized video", true, IsCentered(m.playerBg,m.spinner))
    check_value("Fullscreen status leaves separation", true, m.playbackStatus.translation[1] >= m.spinner.translation[1]+104)
    check_value("Compact video setting still applied", true, m.video.width = 1766 and m.video.height = 994)
    m.top.spinnerSize = 0
    m.busySpinner = {poster:{width:37,height:41},control:"start"}
    OnSpinnerSizeChanged()
    check_value("Shared indicator default keeps native poster size and control", true, m.busySpinner.poster.width = 37 and m.busySpinner.poster.height = 41 and m.busySpinner.control = "start")
    m.top.spinnerSize = 80
    OnSpinnerSizeChanged()
    check_value("Viewport opt-in fixes the native poster square without changing control", true, m.busySpinner.poster.width = 80 and m.busySpinner.poster.height = 80 and m.busySpinner.control = "start")
    print "FAILURES=";m.failures
end sub
