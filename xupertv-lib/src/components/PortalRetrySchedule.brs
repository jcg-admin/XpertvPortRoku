sub RenewFailed(why as String)
    m.renewing = false
    m.setupRetryAllowed = false
    if m.portalRenewalRequired <> true and v4a26() then return
    ' La espera de arranque tiene un presupuesto finito; la renovación
    ' técnica con Home activo conserva su política independiente.
    setupBudgetExhausted = m.setupScreen.visible = true and m.authDone <> true and m.enteredHome <> true and m.retryDelay <> invalid and m.retryDelay >= 60
    if m.retryDelay = invalid or m.retryDelay < 5
        m.retryDelay = 5
    else
        m.retryDelay = m.retryDelay * 2
        if m.retryDelay > 60 then m.retryDelay = 60
    end if
    detail = "Sin conexion."
    terminal = false
    if why = "portal_config_unavailable"
        detail = "No se pudo leer la configuración local del Portal. (PORTAL-001)"
        terminal = true
    else if why = "portal_activation_unavailable" or why = "missing_url"
        detail = "No se pudo preparar la activación del Portal. (PORTAL-002)"
        terminal = true
    else if why = "http_401" or why = "http_403"
        detail = "El servicio no permitió el acceso. (PORTAL-003)"
        terminal = true
    else if why = "portal_registration_response_invalid" or why = "portal_activation_response_invalid"
        detail = "El Portal no confirmó la activación. (PORTAL-004)"
    else if why = "non_json_response" or why = "invalid_response"
        detail = "La respuesta del servicio no es válida."
    else if why = "portal_session_storage_unavailable"
        detail = "No se pudo confirmar la sesión técnica en el almacenamiento local. (PORTAL-005)"
        terminal = true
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
    if terminal
        if m.portalRenewalRequired = true then m.portalRenewalBlocked = true
        m.retryDelay = 0
        m.setupScreen.status = detail
        m.setupScreen.busy = false
        return
    end if
    if setupBudgetExhausted
        m.setupRetryAllowed = true
        m.setupScreen.status = detail + " Se agotaron los reintentos. Presiona OK para reintentar."
        m.setupScreen.busy = false
        return
    end if
    ' Cada programación tiene un dueño distinto, aunque quede un evento en cola.
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid or not timer.ObserveField("fire", "OnRetryTick")
        m.setupScreen.status = detail + " No se pudo programar el reintento."
        if m.setupScreen.visible = true and m.authDone <> true and m.enteredHome <> true
            m.setupRetryAllowed = true
            m.setupScreen.status = m.setupScreen.status + " Presiona OK para reintentar."
        end if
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
