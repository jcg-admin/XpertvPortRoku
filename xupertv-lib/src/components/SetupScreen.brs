sub init()
    m.setupSpinner = m.top.FindNode("setupSpinner")
    m.busyGroup = m.top.FindNode("busyGroup")
    m.top.ObserveField("visible", "OnSetupBusyChanged")
    OnSetupBusyChanged()
end sub

sub OnSetupBusyChanged()
    if m.setupSpinner = invalid or m.busyGroup = invalid then return
    active = m.top.busy = true and m.top.visible = true
    if active
        m.setupSpinner.control = "start"
    else
        m.setupSpinner.control = "stop"
    end if
    m.busyGroup.visible = active
end sub
