sub init()
    m.setupSpinner = m.top.FindNode("setupSpinner")
    m.busyGroup = m.top.FindNode("busyGroup")
    m.setupHint = m.top.FindNode("setupHint")
    m.setupPanel = m.top.FindNode("setupPanel")
    if m.setupHint <> invalid
        m.statusBusyTranslation = m.setupHint.translation
        m.statusBusyHeight = m.setupHint.height
        m.setupHint.ObserveField("text", "OnSetupBusyChanged")
    end if
    m.top.ObserveField("visible", "OnSetupBusyChanged")
    OnSetupBusyChanged()
end sub

sub OnSetupBusyChanged()
    if m.setupSpinner = invalid or m.busyGroup = invalid then return
    active = m.top.busy = true and m.top.visible = true
    if active
        if m.setupSpinner.control <> "start" then m.setupSpinner.control = "start"
    else
        if m.setupSpinner.control <> "stop" then m.setupSpinner.control = "stop"
    end if
    m.busyGroup.visible = active
    if m.setupHint = invalid or m.setupPanel = invalid then return
    statusPresent = m.setupHint.text <> ""
    m.setupPanel.visible = m.top.visible = true and (active or statusPresent)
    m.setupHint.visible = m.top.visible = true and statusPresent
    if active
        m.setupHint.translation = m.statusBusyTranslation
        m.setupHint.height = m.statusBusyHeight
    else
        ' Sin spinner ni acción de cancelar, dedicar el panel al aviso real.
        m.setupHint.translation = [m.statusBusyTranslation[0], m.setupPanel.translation[1] + 24]
        m.setupHint.height = m.setupPanel.height - 48
    end if
end sub
