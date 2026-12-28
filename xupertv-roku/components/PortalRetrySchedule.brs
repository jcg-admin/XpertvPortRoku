sub RenewFailed(why as String)
    m.renewing = false
    if m.portalRenewalRequired <> true and v4a26() then return
    if m.retryDelay = invalid or m.retryDelay < 5
        m.retryDelay = 5
    else
        m.retryDelay = m.retryDelay * 2
        if m.retryDelay > 60 then m.retryDelay = 60
    end if
    detail = "Sin conexion."
    if why = "http_401" or why = "http_403"
        detail = "El servicio no permitió el acceso."
    else if why = "non_json_response" or why = "invalid_response"
        detail = "La respuesta del servicio no es válida."
    else if why = "portal_observer_unavailable"
        detail = "No se pudo observar la tarea del servicio."
    else if why = "http_409"
        detail = "El servicio devolvió HTTP 409 (conflicto)."
    else if Left(why, 5) = "http_"
        detail = "El servicio devolvió un error HTTP."
    end if
    previousTimer = m.retryTimer
    m.retryTimer = invalid
    if previousTimer <> invalid
        previousTimer.UnobserveField("fire")
        previousTimer.control = "stop"
    end if
    ' Cada programación tiene un dueño distinto, aunque quede un evento en cola.
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid or not timer.ObserveField("fire", "OnRetryTick")
        m.setupScreen.status = detail + " No se pudo programar el reintento."
        m.setupScreen.busy = false
        return
    end if
    timer.repeat = false
    timer.duration = m.retryDelay
    m.retryTimer = timer
    m.setupScreen.status = detail + " Reintentando en " + m.retryDelay.ToStr() + " s..."
    timer.control = "start"
end sub
sub OnRetryTick(event as Object)
    if m.renewing = true or m.retryTimer = invalid then return
    owner = event.GetRoSGNode()
    if owner = invalid then return
    if not m.retryTimer.IsSameNode(owner) then return
    m.retryTimer = invalid
    owner.UnobserveField("fire")
    if m.portalRenewalRequired <> true and v4a26() then return
    m.setupScreen.status = "Conectando con XuperTV..."
    RegisterAccount()
end sub
