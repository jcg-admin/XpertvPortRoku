sub StopRecoveryTimers()
    if m.watchTimer <> invalid then m.watchTimer.control = "stop"
    if m.recoveryTimer <> invalid then m.recoveryTimer.control = "stop"
    m.watchTimer = invalid
    m.recoveryTimer = invalid
end sub
sub RecoveryCancel()
    StopRecoveryTimers()
    m.recoveryGeneration = m.recoveryGeneration + 1
    m.recoveryState = "IDLE"
    m.player.statusMessage = ""
end sub
sub RecoveryWatch(kind as String, seconds as Integer)
    if m.watchTimer <> invalid
        if kind = "buffering" and m.watchTimer.kind = kind and m.watchTimer.generation = m.recoveryGeneration then return
        m.watchTimer.control = "stop"
    end if
    t = CreateObject("roSGNode", "Timer")
    t.AddField("generation", "integer", false)
    t.AddField("kind", "string", false)
    t.generation = m.recoveryGeneration
    t.kind = kind
    t.duration = seconds
    t.repeat = false
    t.ObserveField("fire", "OnRecoveryWatch")
    m.watchTimer = t
    t.control = "start"
end sub
sub OnRecoveryWatch(event as Object)
    t = event.GetRoSGNode()
    if t = invalid then return
    if m.watchTimer = invalid then return
    if not t.isSameNode(m.watchTimer) then return
    if t.generation <> m.recoveryGeneration then return
    if m.recoveryState <> "LOADING" and m.recoveryState <> "PLAYING" then return
    if t.kind = "buffering" and m.player.state <> "buffering"
        m.watchTimer = invalid
        t.control = "stop"
        return
    end if
    if t.kind = "buffering"
        m.watchTimer = invalid
        t.control = "stop"
    end if
    RecoveryQueue("timeout_" + SafeStr(t.kind))
end sub
function RecoveryKey(idx as Integer) as String
    if idx < 0 or idx >= m.items.Count() then return ""
    k = LiveStableId(m.items[idx])
    if k = "" then k = "i" + idx.ToStr()
    return k
end function
function RecoveryEligible(idx as Integer) as Boolean
    if idx < 0 or idx >= m.items.Count() then return false
    it = m.items[idx]
    if SafeStr(it.channelCode) = "" then return false
    if m.recoveryTried[RecoveryKey(idx)] <> invalid then return false
    locked = IsLocked(it)
    if m.catIdx >= 0 and m.catIdx < m.categories.Count() and IsCatAdult(m.categories[m.catIdx]) then locked = true
    return not locked or m.adultUnlocked
end function
sub RecoveryQueue(reason as String)
    if not m.liveFullscreen or not m.player.visible then return
    if m.recoveryState = "RECOVERING" or m.recoveryState = "FAILED" then return
    if m.watchTimer <> invalid then m.watchTimer.control = "stop"
    m.watchTimer = invalid
    m.pendingLiveSave = invalid
    m.recoveryTried[RecoveryKey(m.gridIdx)] = true
    m.recoveryState = "RECOVERING"
    m.player.statusMessage = "Canal no disponible · Probando siguiente"
    if m.livePreviewOwner <> invalid and m.livePreviewOwner.directSelection = true
        m.player.statusMessage = "Canal no disponible"
        if not m.recoveryRetryUsed then m.player.statusMessage = "Canal no disponible · Reintentando"
    end if
    t = CreateObject("roSGNode", "Timer")
    if t <> invalid
        if t.AddField("generation", "integer", false) and t.AddField("reason", "string", false)
            t.generation = m.recoveryGeneration
            t.reason = reason
            t.duration = 0.05
            t.repeat = false
            if t.ObserveField("fire", "OnRecoveryTransition")
                m.recoveryTimer = t
                t.control = "start"
                return
            end if
        end if
    end if
    CompleteLiveRecoveryFailure("No se pudo reintentar · OK Opciones · Atrás Regresar")
end sub
sub OnRecoveryTransition(event as Object)
    t = event.GetRoSGNode()
    if t = invalid then return
    if m.recoveryTimer = invalid then return
    if not t.isSameNode(m.recoveryTimer) then return
    if t.generation <> m.recoveryGeneration or m.recoveryState <> "RECOVERING" then return
    current = m.gridIdx
    owner = m.livePreviewOwner
    if owner <> invalid and owner.directSelection = true
        if owner.generation <> m.recoveryGeneration or owner.scope <> CurrentWatchScope() then return
        if current < 0 or current >= m.items.Count() or owner.item = invalid then return
        if SafeStr(owner.item.channelCode) = "" or SafeStr(owner.item.channelCode) <> SafeStr(m.player.channelCode) or SafeStr(owner.item.channelCode) <> SafeStr(m.items[current].channelCode) then return
        if LiveStableId(owner.item) <> LiveStableId(m.items[current]) or IsLocked(m.items[current]) then return
        if not m.recoveryRetryUsed
            m.recoveryRetryUsed = true
            m.recoveryInternal = true
            PlayLiveItem(current, true)
            m.recoveryInternal = false
        else
            CompleteLiveRecoveryFailure("LIVE-003 · Canal no disponible · Atrás Regresar")
        end if
        return
    end if
    if m.recoveryWasPlaying and not m.recoveryRetryUsed
        m.recoveryRetryUsed = true
        m.recoveryInternal = true
        PlayLiveItem(current, true)
        m.recoveryInternal = false
        return
    end if
    for offset = 1 to m.items.Count()
        idx = (current + offset) mod m.items.Count()
        if RecoveryEligible(idx)
            m.recoveryRetryUsed = false
            m.recoveryInternal = true
            PlayLiveItem(idx, true)
            m.recoveryInternal = false
            return
        end if
    end for
    CompleteLiveRecoveryFailure("LIVE-003 · No hay canales disponibles · OK Opciones · Atrás Regresar")
end sub

sub CompleteLiveRecoveryFailure(message as String)
    ' Registrar sólo el resultado terminal de la reproducción vigente.
    owner = m.livePreviewOwner
    scope = CurrentWatchScope()
    if m.recoveryState = "RECOVERING" and owner <> invalid and scope <> invalid and m.player.visible = true
        if owner.scope = scope and owner.protected = false and owner.generation = m.recoveryGeneration and m.player.requestGeneration = owner.generation
            if owner.item <> invalid and SafeStr(owner.item.channelCode) <> "" and SafeStr(owner.item.channelCode) = SafeStr(m.player.channelCode)
                m.recentLiveDiagnostic = {scope:scope,code:"LIVE-003"}
            end if
        end if
    end if
    m.recoveryState = "FAILED"
    StopRecoveryTimers()
    m.switchingLive = false
    m.player.control = "stop"
    m.player.statusMessage = message
end sub

function GetRecentLiveDiagnostic() as Dynamic
    observation = m.recentLiveDiagnostic
    scope = CurrentWatchScope()
    if observation = invalid then return invalid
    if scope = invalid or observation.scope <> scope
        m.recentLiveDiagnostic = invalid
        return invalid
    end if
    if observation.code = "LIVE-003" then return observation.code
    return invalid
end function
