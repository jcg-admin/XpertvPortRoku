sub init()
    m.setupScreen = m.top.FindNode("setupScreen")
    m.homeScreen  = m.top.FindNode("homeScreen")
    m.debugScreen = m.top.FindNode("debugScreen")
    m.introAudio  = m.top.FindNode("introAudio")
    m.settingsScreen = m.top.FindNode("settingsScreen")
    m.uiObserversReady = WireMainUiObservers()

    if m.top.deferLibraryActivation <> true
        ActivateMainUi()
    else
        m.libraryUiInitialized = true
        OnLibraryStartRequested()
    end if
end sub
function WireMainUiObservers() as Boolean
    debugReady = true
    if m.debugScreen <> invalid then debugReady = m.debugScreen.ObserveField("action", "OnDebugAction")
    showDebugReady = m.top.ObserveField("showDebug", "OnShowDebug")
    settingsReady = false
    if m.settingsScreen <> invalid then settingsReady = m.settingsScreen.ObserveField("action", "OnSettingsAction")
    showSettingsReady = m.top.ObserveField("showSettings", "OnShowSettings")
    sessionReady = m.top.ObserveField("sessionStale", "OnSessionStale")
    ready = debugReady and showDebugReady and settingsReady and showSettingsReady and sessionReady
    if ready then return true
    ' Retirar sólo los observadores instalados por esta activación fallida.
    if m.debugScreen <> invalid and debugReady then m.debugScreen.UnobserveField("action")
    if showDebugReady then m.top.UnobserveField("showDebug")
    if settingsReady then m.settingsScreen.UnobserveField("action")
    if showSettingsReady then m.top.UnobserveField("showSettings")
    if sessionReady then m.top.UnobserveField("sessionStale")
    return false
end function
sub RetireOwnedPlaybackContext()
    if m.homeScreen <> invalid then m.homeScreen.CallFunc("RetirePlaybackContext")
    ' Ajustes conserva su foco, pero la presentación del dueño retirado
    ' no puede permanecer visible después de cambiar contexto.
    if m.settingsScreen = invalid then return
    if m.settingsScreen.visible = true then m.settingsScreen.CallFunc("SetRuntimeDiagnostic", invalid)
end sub
sub ActivateMainUi()
    if m.libraryActivationRetired = true or m.mainUiActivated = true or m.uiObserversReady <> true then return
    if m.top.deferLibraryActivation = true
        if m.setupScreen = invalid or m.homeScreen = invalid or m.settingsScreen = invalid then return
    end if
    m.mainUiActivated = true
    m.introDone    = false
    m.enteredHome  = false
    m.introTimer   = invalid
    m.authDone     = v4a26()
    m.startupScopeRecoveryPending = m.authDone
    if m.authDone then RetryCachedWatchMigration()
    RetireOwnedPlaybackContext()
    m.homeScreen.CallFunc("RefreshHistoryScope")
    m.homeScreen.visible  = false
    m.setupScreen.visible = true
    m.setupScreen.SetFocus(true)
    if m.authDone
        m.setupScreen.busy   = false
        m.setupScreen.status = ""
    else
        m.setupScreen.busy   = true
        m.setupScreen.status = "Conectando con XuperTV..."
        m.renewing = false
        m.retryDelay = 0
        RegisterAccount()
    end if
    PlayStartupIntro()
end sub
sub OnLibraryStartRequested()
    if m.top.deferLibraryActivation <> true or m.libraryUiInitialized <> true then return
    if m.top.libraryStartRequested <> true
        if m.libraryActivationStarted = true then RetireLibraryActivation()
        return
    end if
    if m.libraryActivationRetired = true or m.libraryActivationStarted = true then return
    m.libraryActivationStarted = true
    if m.top.GetParent() = invalid or m.setupScreen = invalid or m.homeScreen = invalid or m.settingsScreen = invalid
        m.top.libraryActivationStatus = "failed"
        return
    end if
    ActivateMainUi()
    if m.mainUiActivated = true
        m.top.libraryActivationStatus = "ready"
    else
        m.top.libraryActivationStatus = "failed"
    end if
end sub


sub RetireLibraryActivation()
    if m.libraryActivationRetired = true then return
    m.libraryActivationRetired = true
    m.mainUiActivated = false
    m.renewing = false
    m.homeResumePending = false
    m.startupScopeRecoveryPending = false
    m.introDone = true
    RetirePortalSetupWork()
    RetireIntroTimer()
    if m.introAudio <> invalid
        m.introAudio.UnobserveField("state")
        m.introAudio.control = "stop"
        m.introAudio.content = invalid
    end if
    RetireOwnedPlaybackContext()
    if m.uiObserversReady = true
        m.uiObserversReady = false
        if m.debugScreen <> invalid then m.debugScreen.UnobserveField("action")
        if m.settingsScreen <> invalid then m.settingsScreen.UnobserveField("action")
        m.top.UnobserveField("showDebug")
        m.top.UnobserveField("showSettings")
        m.top.UnobserveField("sessionStale")
    end if
    m.top.libraryActivationStatus = "retired"
end sub

sub PlayStartupIntro()
    if m.introDone then return
    RetireIntroTimer()
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid
        FinishIntro()
        return
    end if
    timer.duration = 0.5
    timer.repeat = false
    if not timer.ObserveField("fire", "OnIntroTimeout")
        timer.UnobserveField("fire")
        FinishIntro()
        return
    end if
    m.introTimer = timer
    timer.control = "start"
end sub
sub RetireIntroTimer()
    timer = m.introTimer
    m.introTimer = invalid
    if timer <> invalid
        timer.UnobserveField("fire")
        timer.control = "stop"
    end if
end sub
sub OnIntroAudioState(event as Object)
    st = SafeStr(event.GetData())
    print "[XuperIntro] audio state="; st
    if st = "finished" or st = "error"
        FinishIntro()
    end if
end sub
sub OnIntroTimeout(event as Object)
    if event = invalid or m.introTimer = invalid then return
    sender = event.GetRoSGNode()
    if sender = invalid then return
    if not m.introTimer.IsSameNode(sender) then return
    FinishIntro()
end sub
sub FinishIntro()
    if m.introDone then return
    m.introDone = true
    RetireIntroTimer()
    if m.introAudio <> invalid
        m.introAudio.UnobserveField("state")
        m.introAudio.control = "stop"
        m.introAudio.content = invalid
    end if
    TryEnterHome()
end sub
sub TryEnterHome()
    if m.introDone and m.authDone and not m.enteredHome
        m.enteredHome = true
        ShowHome()
        ' Conserva Home utilizable y no fuerza reintentos con contexto válido.
        if m.startupScopeRecoveryPending = true
            m.startupScopeRecoveryPending = false
            ' El almacenamiento local incierto no requiere renovar el Portal.
            if m.renewing <> true and not WatchStorageUnavailable() and CurrentWatchScope() = invalid then RegisterAccount()
        end if
    end if
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if m.top.deferLibraryActivation = true and m.mainUiActivated <> true then return false
    if not press then return false
    if not m.introDone and (key = "OK" or key = "play" or key = "select")
        FinishIntro()
        return true
    end if
    ' Sólo el setup visible y no autenticado controla estos comandos.
    if m.setupScreen = invalid or m.setupScreen.visible <> true or m.authDone = true or m.enteredHome = true then return false
    if key = "back" and (m.renewing = true or m.retryTimer <> invalid)
        RetirePortalSetupWork()
        m.renewing = false
        m.setupRetryAllowed = true
        m.setupScreen.busy = false
        m.setupScreen.status = "Conexión cancelada. Presiona OK para reintentar."
        return true
    end if
    if key = "OK" and m.setupRetryAllowed = true and m.renewing <> true and m.retryTimer = invalid
        m.retryDelay = 0
        m.setupScreen.busy = true
        m.setupScreen.status = "Conectando con XuperTV..."
        RegisterAccount()
        return true
    end if
    return false
end function
sub OnShowSettings(event as Object)
    if m.top.deferLibraryActivation = true and m.mainUiActivated <> true then return
    if event.GetData() <> true then return
    m.top.showSettings = false
    if not CanOpenSceneOverlay(m.homeScreen, m.settingsScreen, m.debugScreen) then return
    m.homeScreen.CallFunc("RefreshHistoryScope", true)
    m.homeScreen.settingsOverlayVisible = true
    ShowOverlayFromHome(m.homeScreen, m.settingsScreen)
end sub
sub OnSettingsAction(event as Object)
    if m.top.deferLibraryActivation = true and m.mainUiActivated <> true then return
    if not SceneOverlayOwnsAction(m.settingsScreen, event) then return
    action = SafeStr(event.GetData())
    if action = "historyCleared"
        m.homeScreen.CallFunc("ClearHistoryMemory")
    else if action = "favoritesCleared"
        m.homeScreen.CallFunc("ClearFavoritesMemory")
    else if action = "runtimeDiagnosticRefresh"
        player = m.homeScreen.FindNode("player")
        recentVod = m.homeScreen.CallFunc("GetRecentVodDiagnostic")
        recentLive = m.homeScreen.CallFunc("GetRecentLiveDiagnostic")
        observation = BuildSettingsRuntimeSnapshot(m.renewing, m.portalRenewalRequired, m.portalRenewalBlocked, m.authDone, player, recentVod, recentLive)
        m.settingsScreen.CallFunc("SetRuntimeDiagnostic", observation)
    else if action = "temporaryCacheClear"
        scope = m.settingsScreen.CallFunc("TakeTemporaryCacheRequest")
        if scope = invalid then return
        result = m.homeScreen.CallFunc("ClearTemporaryCatalogCache", scope)
        m.settingsScreen.CallFunc("ShowTemporaryCacheResult", result)
    else if action = "close"
        m.homeScreen.CallFunc("RefreshHistoryScope", true)
        m.homeScreen.settingsOverlayVisible = false
        ReturnFromOverlay(m.settingsScreen, m.homeScreen)
        m.homeResumePending = ResumeDeferredHome(m.homeScreen, m.homeResumePending)
        m.homeScreen.CallFunc("ResumeHistoryArtwork")
    end if
end sub
sub RetirePortalSetupWork()
    registration = m.regTask
    activation = m.actTask
    retryTimer = m.retryTimer
    ' Retirar a los dueños antes de entregar STOP o aceptar callbacks.
    m.regTask = invalid
    m.actTask = invalid
    m.retryTimer = invalid
    if registration <> invalid
        registration.UnobserveField("rawResp")
        registration.UnobserveField("error")
        registration.control = "STOP"
    end if
    if activation <> invalid
        activation.UnobserveField("rawResp")
        activation.UnobserveField("error")
        activation.control = "STOP"
    end if
    if retryTimer <> invalid
        retryTimer.UnobserveField("fire")
        retryTimer.control = "stop"
    end if
end sub
sub ShowSetup()
    m.homeResumePending = false
    m.startupScopeRecoveryPending = false
    RetirePortalSetupWork()
    m.portalRenewalRequired = false
    m.portalRenewalBlocked = false
    m.enteredHome = false
    m.authDone    = false
    m.introDone   = true
    RetireOwnedPlaybackContext()
    m.homeScreen.CallFunc("RefreshHistoryScope")
    m.homeScreen.visible  = false
    m.setupScreen.visible = true
    m.setupScreen.busy    = true
    m.setupScreen.SetFocus(true)
    m.setupScreen.status  = "Conectando con XuperTV..."
    m.renewing = false
    m.retryDelay = 0
    RegisterAccount()
end sub
sub ShowHome()
    m.enteredHome = true
    m.setupScreen.busy    = false
    m.setupScreen.visible = false
    m.homeScreen.CallFunc("RefreshHistoryScope")
    m.homeScreen.visible  = true
    if SceneHasVisibleOverlay(m.settingsScreen, m.debugScreen)
        ' La renovación no debe reiniciar el catálogo ni quitar el foco modal.
        m.homeResumePending = true
        return
    end if
    m.homeResumePending = false
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub
sub OnShowDebug(event as Object)
    if m.top.deferLibraryActivation = true and m.mainUiActivated <> true then return
    if event.GetData() <> true then return
    m.top.showDebug = false
    if not CanOpenSceneOverlay(m.homeScreen, m.debugScreen, m.settingsScreen) then return
    ShowOverlayFromHome(m.homeScreen, m.debugScreen)
end sub
sub OnDebugAction(event as Object)
    if m.top.deferLibraryActivation = true and m.mainUiActivated <> true then return
    if not SceneOverlayOwnsAction(m.debugScreen, event) then return
    action = SafeStr(event.GetData())
    if action = "renew"
        ReturnFromOverlay(m.debugScreen, m.homeScreen)
        m.homeResumePending = ResumeDeferredHome(m.homeScreen, m.homeResumePending)
        ' Sólo esta orden explícita del overlay vigente rearma una
        ' renovación terminal. Las señales automáticas siguen bloqueadas.
        m.portalRenewalBlocked = false
        m.top.sessionStale = true      ' re-registra y recarga el Home
    else if action = "wipe"
        RetireOwnedPlaybackContext()
        if not v4a24()
            m.debugScreen.CallFunc("ShowTechnicalResetFailure")
            return
        end if
        CloseDebug()
        ShowSetup()
    else if action = "close"
        CloseDebug()
        ShowHome()
    end if
end sub
sub CloseDebug()
    if m.debugScreen <> invalid then m.debugScreen.visible = false
end sub
sub OnSessionStale(event as Object)
    if m.top.deferLibraryActivation = true and m.mainUiActivated <> true then return
    if event.GetData() <> true then return
    m.top.sessionStale = false
    if m.portalRenewalBlocked = true then return
    if m.renewing = true then return
    if m.portalRenewalRequired = true and m.retryTimer <> invalid then return
    if not v4a26() then return
    ' El contexto persistido no confirma que el Portal acepte la sesión.
    m.portalRenewalRequired = true
    RegisterAccount()
end sub
sub RegisterAccount()
    m.setupRetryAllowed = false
    m.renewing = true
    if v4a21() = invalid
        RenewFailed("portal_config_unavailable")
        return
    end if
    if v4a27() = invalid
        RenewFailed("portal_session_storage_unavailable")
        return
    end if
    m.fp = v4a34()
    t = Api_OpTask("snToken", m.fp)
    if t = invalid
        RenewFailed("portal_activation_unavailable")
        return
    end if
    if m.regTask <> invalid then m.regTask.control = "STOP"
    m.regTask = t
    if not t.ObserveField("rawResp", "OnRenewSnToken") or not t.ObserveField("error", "OnRenewError")
        m.regTask = invalid
        t.UnobserveField("rawResp")
        t.UnobserveField("error")
        t.control = "STOP"
        RenewFailed("portal_observer_unavailable")
        return
    end if
    m.regTask.control = "RUN"
end sub
sub OnRenewSnToken(event as Object)
    if m.renewing <> true or m.regTask = invalid then return
    source = event.GetRoSGNode()
    if source = invalid then return
    if not m.regTask.IsSameNode(source) then return
    m.regTask = invalid
    source.UnobserveField("rawResp")
    source.UnobserveField("error")
    data = Api_ParseOp(event.GetData())
    if Type(data) <> "roAssociativeArray" or not IsValidStr(data.snToken) or data.snToken.Trim() = ""
        RenewFailed("portal_registration_response_invalid")
        return
    end if
    if IsValidStr(data.sn) and data.sn.Trim() <> ""
        m.newSn = data.sn
    else
        k = v4a21()
        m.newSn = v4a16(data.snToken + SafeStr(k.snSecret))
    end if
    m.newSnToken = data.snToken
    t = Api_OpTask("active", { snToken: m.newSnToken, sn: m.newSn })
    if t = invalid
        RenewFailed("portal_activation_unavailable")
        return
    end if
    if m.actTask <> invalid then m.actTask.control = "STOP"
    m.actTask = t
    if not t.ObserveField("rawResp", "OnRenewActive") or not t.ObserveField("error", "OnRenewError")
        m.actTask = invalid
        t.UnobserveField("rawResp")
        t.UnobserveField("error")
        t.control = "STOP"
        RenewFailed("portal_observer_unavailable")
        return
    end if
    m.actTask.control = "RUN"
end sub
sub OnRenewActive(event as Object)
    if m.regTask <> invalid then return
    if m.renewing <> true or m.actTask = invalid then return
    source = event.GetRoSGNode()
    if source = invalid then return
    if not m.actTask.IsSameNode(source) then return
    m.actTask = invalid
    source.UnobserveField("rawResp")
    source.UnobserveField("error")
    data = Api_ParseOp(event.GetData())
    if Type(data) <> "roAssociativeArray" or not IsValidStr(data.userId) or data.userId.Trim() = ""
        RenewFailed("portal_activation_response_invalid")
        return
    end if
    portalCode = "masnew"
    if IsValidStr(data.portalCode) and data.portalCode.Trim() <> "" then portalCode = data.portalCode
    entries = data.portalCodeList
    if Type(entries) = "roArray" and entries.Count() > 0
        firstEntry = entries[0]
        if Type(firstEntry) = "roAssociativeArray" and IsValidStr(firstEntry.portalCode) and firstEntry.portalCode.Trim() <> ""
            portalCode = firstEntry.portalCode
        end if
    end if
    nextWatchScope = BuildVerifiedWatchScope(data, portalCode)
    if m.enteredHome and (nextWatchScope = invalid or nextWatchScope <> CurrentWatchScope())
        RetireOwnedPlaybackContext()
    end if
    id = v4a27()
    if id = invalid
        RenewFailed("portal_session_storage_unavailable")
        return
    end if
    ' Guardar primero la nueva sesión y el marcador exacto; sólo entonces
    ' se puede mover el contexto local previamente verificado.
    pendingWatchMigration = PendingLegacyWatchMigrationScope(portalCode, nextWatchScope)
    stored = v4a23({
        sn:         m.newSn,
        snToken:    m.newSnToken,
        drmId:      id.drmId,
        reserve1:   id.reserve1,
        userId:     data.userId,
        userToken:  SafeStr(data.userToken),
        portalCode: portalCode,
        watchScope: nextWatchScope,
        watchMigrationScope: pendingWatchMigration,
        watchMigrationBinding: WatchMigrationBinding(pendingWatchMigration, nextWatchScope),
        kv:         v4a21_activeKv()
    })
    if not stored
        RenewFailed("portal_session_storage_unavailable")
        return
    end if
    if pendingWatchMigration <> invalid
        RetryCachedWatchMigration()
        if not v4a26()
            RenewFailed("portal_session_storage_unavailable")
            return
        end if
    end if
    m.portalRenewalRequired = false
    m.renewing = false
    m.retryDelay = 0
    retryTimer = m.retryTimer
    m.retryTimer = invalid
    if retryTimer <> invalid then retryTimer.control = "stop"
    m.authDone = true
    m.homeScreen.sessionRenewed = m.enteredHome
    if m.enteredHome
        ShowHome()
    else
        m.setupScreen.busy = false
        TryEnterHome()
    end if
end sub
sub OnRenewError(event as Object)
    if m.renewing <> true then return
    source = event.GetRoSGNode()
    if source = invalid then return
    ' La primera etapa vigente invalida errores de activaciones anteriores.
    if m.regTask <> invalid
        if not m.regTask.IsSameNode(source) then return
        m.regTask = invalid
    else
        if m.actTask = invalid then return
        if not m.actTask.IsSameNode(source) then return
        m.actTask = invalid
    end if
    source.UnobserveField("rawResp")
    source.UnobserveField("error")
    RenewFailed(SafeStr(event.GetData()))
end sub
