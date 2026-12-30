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
    m.top = {spinnerSize:56,centerWidth:400,centerHeight:100}
    OnSpinnerSizeChanged()
    check_value("Explicit spinner centers inside effective container", true, m.busySpinner.translation <> invalid and m.busySpinner.translation[0] = 172 and m.busySpinner.translation[1] = 22)
    m.top.centerWidth = 300
    m.top.centerHeight = 80
    OnSpinnerSizeChanged()
    check_value("Viewport change recalculates both axes", true, m.busySpinner.translation <> invalid and m.busySpinner.translation[0] = 122 and m.busySpinner.translation[1] = 12)
    m.top.centerHeight = 30
    OnSpinnerSizeChanged()
    check_value("Small container keeps indicator within bounds", true, m.busySpinner.translation <> invalid and m.busySpinner.poster.width = 30 and m.busySpinner.poster.height = 30 and m.busySpinner.translation[0] = 135 and m.busySpinner.translation[1] = 0)
    m.top.centerWidth = 0
    OnSpinnerSizeChanged()
    check_value("Removing container restores explicit size and local origin", true, m.busySpinner.translation <> invalid and m.busySpinner.poster.width = 56 and m.busySpinner.translation[0] = 0 and m.busySpinner.translation[1] = 0)
    m.top.centerWidth = 200
    m.top.centerHeight = 100
    OnSpinnerSizeChanged()
    m.top.spinnerSize = 0
    OnSpinnerSizeChanged()
    check_value("Removing size restores native geometry without stale offset", true, m.busySpinner.translation <> invalid and m.busySpinner.poster.width = 37 and m.busySpinner.poster.height = 41 and m.busySpinner.translation[0] = 0 and m.busySpinner.translation[1] = 0)
    check_value("Centering preserves animation control", true, m.busySpinner.control = "start")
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
