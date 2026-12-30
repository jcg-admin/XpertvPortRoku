sub Main()
    m.failures = 0
    m.frameTop = {}
    m.frameBottom = {}
    m.frameLeft = {}
    m.frameRight = {}
    m.top = {frameWidth:418,frameHeight:72}
    UpdateFocusFrame()
    check_value("Rectangle top and bottom remain inside category", true, m.frameTop.width = 418 and m.frameBottom.translation[1] = 68)
    check_value("Side edges avoid overlapping the corners", true, m.frameLeft.height = 64 and m.frameLeft.translation[1] = 4 and m.frameRight.translation[0] = 414)
    m.top.frameWidth = 1200
    m.top.frameHeight = 58
    UpdateFocusFrame()
    check_value("Action rectangle resizes without stale geometry", true, m.frameRight.translation[0] = 1196 and m.frameBottom.translation[1] = 54)
    m.top.frameHeight = 0
    UpdateFocusFrame()
    check_value("Invalid rectangle hides all four edges", true, not m.frameTop.visible and not m.frameBottom.visible and not m.frameLeft.visible and not m.frameRight.visible)
    m.top = {spinnerSize:0}
    m.busySpinner = {poster:{width:37,height:41},control:"start"}
    OnSpinnerSizeChanged()
    check_value("Unspecified indicator preserves native dimensions", true, m.busySpinner.poster.width = 37 and m.busySpinner.poster.height = 41)
    m.top.spinnerSize = 80
    OnSpinnerSizeChanged()
    m.top.spinnerSize = 56
    OnSpinnerSizeChanged()
    check_value("Resize keeps a square without restarting control", true, m.busySpinner.poster.width = 56 and m.busySpinner.poster.height = 56 and m.busySpinner.control = "start")
    m.top.spinnerSize = 0
    OnSpinnerSizeChanged()
    check_value("Relinquishing explicit size restores native dimensions", true, m.busySpinner.poster.width = 37 and m.busySpinner.poster.height = 41 and m.busySpinner.control = "start")
    m.top = {busy:false,visible:true}
    m.setupSpinner = {control:"start"}
    m.busyGroup = {visible:true}
    OnSetupBusyChanged()
    check_value("Idle setup retires the spinner and cancellation hint", true, m.setupSpinner.control = "stop" and not m.busyGroup.visible)
    m.top.busy = true
    OnSetupBusyChanged()
    check_value("Visible busy setup starts its spinner", true, m.setupSpinner.control = "start" and m.busyGroup.visible)
    m.top.visible = false
    OnSetupBusyChanged()
    check_value("Hidden setup retires even if busy is still true", true, m.setupSpinner.control = "stop" and not m.busyGroup.visible)
    m.top.visible = true
    OnSetupBusyChanged()
    check_value("Returning to a busy setup restores visual feedback", true, m.setupSpinner.control = "start" and m.busyGroup.visible)
    print "FAILURES=";m.failures
end sub
