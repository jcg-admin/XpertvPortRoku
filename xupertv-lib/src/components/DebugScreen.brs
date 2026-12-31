sub init()
    m.info    = m.top.FindNode("dbgInfo")
    m.items   = [m.top.FindNode("dbgOpt0"), m.top.FindNode("dbgOpt1"), m.top.FindNode("dbgOpt2")]
    m.bgs     = [m.top.FindNode("dbgBg0"),  m.top.FindNode("dbgBg1"),  m.top.FindNode("dbgBg2")]
    m.frames  = [m.top.FindNode("dbgFrame0"), m.top.FindNode("dbgFrame1"), m.top.FindNode("dbgFrame2")]
    m.note    = m.top.FindNode("dbgNote")
    m.confirmWipe = false
    m.wipeConfirmArmed = false
    m.idx     = 0
    m.top.ObserveField("visible", "OnShown")
end sub
sub OnShown(event as Object)
    ' Un aviso de ocultación anterior no retira el dueño visible actual.
    if m.top.visible = true and event.GetData() <> true then return
    if event.GetData() <> true or not m.top.visible
        CancelDebugReset()
        Highlight()
        return
    end if
    m.idx = 0
    CancelDebugReset()
    Fill()
    Highlight()
end sub
sub Fill()
    ai = CreateObject("roAppInfo")
    k  = v4a21()
    kitVersion = invalid
    if k <> invalid then kitVersion = k.kitVersion
    t = BuildDebugStatusHeader(ReadAppTitleVersionLabel(ai), kitVersion)
    home = m.top.GetScene().FindNode("homeScreen")
    hw = invalid
    currentFormat = ""
    if home <> invalid
        hw = home.hardwareInfo
        player = home.FindNode("player")
        if player <> invalid and SafeStr(player.detectedVideoFormat) <> ""
            currentFormat = Hardware_CodecLabel(player.detectedVideoFormat)
            if currentFormat = "" then currentFormat = "No determinado"
        end if
    end if
    if hw = invalid then hw = Hardware_Detect()
    t = t + Hardware_DetailText(hw, currentFormat)
    m.info.text = t
end sub
sub Highlight()
    for i = 0 to m.items.Count() - 1
        sel = m.top.visible and (i = m.idx)
        m.frames[i].visible = sel
        m.bgs[i].color = Tern(sel, THEME_ACCENT(), ThemeSecondarySurfaceColor())
        m.items[i].color = THEME_TEXT()
    end for
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not m.top.visible then return false
    if not press
        if key = "OK" and m.confirmWipe then m.wipeConfirmArmed = true
        return false
    end if
    if key = "up"
        if m.idx > 0
            CancelDebugReset()
            m.idx = m.idx - 1
        end if
        Highlight()
        return true
    else if key = "down"
        if m.idx < m.items.Count() - 1
            CancelDebugReset()
            m.idx = m.idx + 1
        end if
        Highlight()
        return true
    else if key = "back"
        if m.confirmWipe
            CancelDebugReset()
        else
            m.top.action = "close"
        end if
        return true
    else if key = "OK"
        Activate()
        return true
    end if
    return false
end function
sub Activate()
    if not m.top.visible then return
    if m.idx = 0
        m.note.text = "Renovando sesión técnica..."
        m.top.action = "renew"
    else if m.idx = 1
        if not m.confirmWipe
            m.confirmWipe = true
            m.wipeConfirmArmed = false
            m.note.text = "Se restablecerá la sesión técnica del proveedor. OK confirmar · Atrás cancelar"
            return
        end if
        if not m.wipeConfirmArmed then return
        CancelDebugReset()
        m.top.action = "wipe"
    else
        m.top.action = "close"
    end if
end sub

sub CancelDebugReset()
    m.confirmWipe = false
    m.wipeConfirmArmed = false
    m.note.text = ""
end sub


sub ShowTechnicalResetFailure()
    if m.top.visible <> true then return
    CancelDebugReset()
    if m.note <> invalid then m.note.text = "No se confirmó el restablecimiento de la sesión técnica. No se inició otra activación."
end sub
