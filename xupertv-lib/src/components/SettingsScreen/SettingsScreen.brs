sub init()
    m.info = m.top.FindNode("deviceInfo")
    m.storageSnapshot = m.top.FindNode("storageSnapshot")
    m.codec = m.top.FindNode("codecStatus")
    m.codec2 = m.top.FindNode("codecStatus2")
    m.avcMark = m.top.FindNode("avcMark")
    m.hevcMark = m.top.FindNode("hevcMark")
    m.status = m.top.FindNode("status")
    m.audioCapability = m.top.FindNode("audioCapability")
    m.labels = [m.top.FindNode("opt0"), m.top.FindNode("opt1"), m.top.FindNode("opt2"), m.top.FindNode("opt3"), m.top.FindNode("opt4"), m.top.FindNode("opt5"), m.top.FindNode("opt6"), m.top.FindNode("opt7"), m.top.FindNode("opt8"), m.top.FindNode("opt9"), m.top.FindNode("opt10"), m.top.FindNode("opt11"), m.top.FindNode("opt12"), m.top.FindNode("opt13")]
    m.bgs = [m.top.FindNode("optBg0"), m.top.FindNode("optBg1"), m.top.FindNode("optBg2"), m.top.FindNode("optBg3"), m.top.FindNode("optBg4"), m.top.FindNode("optBg5"), m.top.FindNode("optBg6"), m.top.FindNode("optBg7"), m.top.FindNode("optBg8"), m.top.FindNode("optBg9"), m.top.FindNode("optBg10"), m.top.FindNode("optBg11"), m.top.FindNode("optBg12"), m.top.FindNode("optBg13")]
    m.actionFrames = [m.top.FindNode("optFrame0"), m.top.FindNode("optFrame1"), m.top.FindNode("optFrame2"), m.top.FindNode("optFrame3"), m.top.FindNode("optFrame4"), m.top.FindNode("optFrame5"), m.top.FindNode("optFrame6"), m.top.FindNode("optFrame7"), m.top.FindNode("optFrame8"), m.top.FindNode("optFrame9"), m.top.FindNode("optFrame10"), m.top.FindNode("optFrame11"), m.top.FindNode("optFrame12"), m.top.FindNode("optFrame13")]
    m.idx = 0
    m.categoryIdx = 0
    m.settingsInActions = false
    m.categoryLabels = []
    m.categoryBgs = []
    m.categoryPanels = []
    m.categoryFrames = []
    for i = 0 to 7
        suffix = i.ToStr()
        m.categoryLabels.Push(m.top.FindNode("category" + suffix))
        m.categoryBgs.Push(m.top.FindNode("categoryBg" + suffix))
        m.categoryPanels.Push(m.top.FindNode("categoryPanel" + suffix))
        m.categoryFrames.Push(m.top.FindNode("categoryFrame" + suffix))
    end for
    m.preferenceRowTitles = {}
    m.preferenceRowValues = {}
    for i = 4 to 12
        suffix = i.ToStr()
        title = m.top.FindNode("optTitle"+suffix)
        value = m.top.FindNode("optValue"+suffix)
        if title <> invalid and value <> invalid
            m.preferenceRowTitles[suffix] = title
            m.preferenceRowValues[suffix] = value
            if m.labels[i].ObserveField("text","OnSettingsPreferenceText")
                PresentSettingsPreferenceRow(i)
            else
                m.labels[i].opacity = 1
                title.visible = false
                value.visible = false
            end if
        end if
    end for
    m.confirmAction = ""
    m.settingsStorageRecovery = invalid
    m.pinDlg = invalid
    m.pinStage = ""
    m.firstPin = ""
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.pinResetMessage = ""
    m.top.ObserveField("visible", "OnSettingsShown")
end sub
sub OnSettingsPreferenceText(event as Object)
    sender = event.GetRoSGNode()
    if sender = invalid then return
    for i = 4 to 12
        if m.labels[i].IsSameNode(sender)
            PresentSettingsPreferenceRow(i)
            return
        end if
    end for
end sub

sub PresentSettingsPreferenceRow(index as Integer)
    suffix = index.ToStr()
    title = m.preferenceRowTitles[suffix]
    value = m.preferenceRowValues[suffix]
    if title = invalid or value = invalid then return
    projection = SettingsPreferenceRow(index,m.labels[index].text)
    m.labels[index].opacity = 1
    title.visible = projection <> invalid
    value.visible = projection <> invalid
    if projection = invalid then return
    title.text = projection.title
    value.text = projection.value
    m.labels[index].opacity = 0
end sub
sub OnSettingsShown(event as Object)
    ' Ignorar el aviso de ocultación que ya no corresponde a la vista.
    if m.top.visible = true and event.GetData() <> true then return
    if event.GetData() <> true or m.top.visible = false
        m.cacheClearScope = invalid
        if m.confirmDlg <> invalid then CloseConfirm(m.confirmDlg)
        m.firstPin = ""
        if m.pinDlg <> invalid
            CloseSettingsPin(m.pinDlg)
        else if m.pinResetTimer <> invalid
            RetireSettingsPinReset()
        end if
        return
    end if
    m.cacheClearScope = invalid
    device = CreateObject("roDeviceInfo")
    ShowConnectionSnapshot(device)
    if m.storageSnapshot <> invalid and m.categoryIdx = 4 then RefreshSettingsStorage()
    hw = Hardware_Detect()
    graphicsMode = invalid
    if device <> invalid then graphicsMode = device.GetDisplayMode()
    m.info.text = BuildSettingsDevicePresentation(hw, graphicsMode)
    m.avcMark.text = "H.264: " + HardwareSupportStatusText(hw.avc)
    m.hevcMark.text = "HEVC/H.265: " + HardwareSupportStatusText(hw.hevc)
    m.avcMark.color = CodecMarkColor(hw.avc)
    m.hevcMark.color = CodecMarkColor(hw.hevc)
    guidance = BuildSettingsCodecGuidance(hw.avc, hw.hevc)
    m.codec.color = guidance.color
    m.codec.text = guidance.text
    m.codec2.text = ""
    if guidance.alternativeNote <> ""
        m.codec2.color = "0xA4DEFFFF"
        m.codec2.text = guidance.alternativeNote
    end if
    m.labels[2].text = Tern(v4a10(), "Cambiar PIN +18", "Configurar PIN +18")
    if m.labels.Count() > 4 then m.labels[4].text = VodNextEpisodeOfferLabel()
    if m.labels.Count() > 5 then m.labels[5].text = SettingsAudioLanguageLabel(AudioLanguagePreference())
    if m.labels.Count() > 6 then m.labels[6].text = SettingsSeekIntervalLabel(SeekIntervalPreference())
    if m.labels.Count() > 9 then UpdateSubtitlePresentationLabels()
    if m.labels.Count() > 10 then m.labels[10].text = SettingsScreenModeLabel(ScreenModePreference())
    if m.labels.Count() > 11 then m.labels[11].text = SettingsVodQualityLabel(VodQualityPreference())
    if m.labels.Count() > 12 then m.labels[12].text = SettingsVodResumeLabel(VodResumePreference())
    m.status.text = ""
    m.settingsInActions = false
    HighlightSettings()
end sub
sub RefreshSettingsStorage()
    if m.settingsStorageRecovery <> invalid
        m.storageSnapshot.text = "Datos locales pendientes de confirmación."
        return
    end if
    reg = CreateObject("roRegistrySection", "jglcustoms")
    scope = CurrentWatchScope()
    value = BuildSettingsStoragePresentation(reg, scope)
    if scope <> CurrentWatchScope() then value = "Contexto local no disponible."
    m.storageSnapshot.text = value
end sub
sub ShowConnectionSnapshot(deviceInfo as Object)
    linked = invalid
    online = invalid
    if deviceInfo <> invalid
        linked = deviceInfo.GetLinkStatus()
        online = deviceInfo.GetInternetStatus()
    end if
    m.connectionSnapshotAvailable = linked <> invalid or online <> invalid
    presentation = BuildSettingsConnectionPresentation(linked, online)
    m.top.FindNode("networkDiagnostic").text = presentation.networkText
    m.top.FindNode("observabilityDiagnostic").text = presentation.limitsText
    m.top.FindNode("runtimeDiagnostic").text = BuildSettingsRuntimeText(invalid)
    m.top.action = "runtimeDiagnosticRefresh"
    if m.audioCapability <> invalid
        aac = Hardware_DecodeAudio(deviceInfo, "aac")
        eac3 = Hardware_DecodeAudio(deviceInfo, "eac3")
        m.audioCapability.text = "Audio del equipo: AAC " + HardwareSupportStatusText(aac) + " · Dolby Digital Plus " + HardwareSupportStatusText(eac3)
    end if
end sub
function CodecMarkColor(value as Dynamic) as String
    if value = invalid then return "0x94A3B8FF"
    if value = true then return "0x34D399FF"
    return "0xFF5A6EFF"
end function
sub HighlightSettings()
    ' El menú lateral sólo selecciona una página; entrar al área de acciones requiere otra tecla.
    for i = 0 to m.categoryLabels.Count() - 1
        selected = i = m.categoryIdx
        m.categoryPanels[i].visible = selected
        m.categoryFrames[i].visible = selected and not m.settingsInActions
        m.categoryBgs[i].color = Tern(selected and not m.settingsInActions, THEME_ACCENT(), Tern(selected, "0x142A46FF", "0x101F38FF"))
        m.categoryLabels[i].color = Tern(selected, "0xFFFFFFFF", "0xE2E8F0FF")
    end for
    for i = 0 to m.labels.Count() - 1
        included = (m.categoryIdx = 5 and i < 2) or (m.categoryIdx = 6 and i = 2) or (m.categoryIdx = 3 and i = 3) or (m.categoryIdx = 0 and (i = 4 or i = 6 or i = 11 or i = 12)) or (m.categoryIdx = 1 and (i = 5 or (i >= 7 and i <= 9))) or (m.categoryIdx = 2 and i = 10) or (m.categoryIdx = 4 and i = 13)
        m.labels[i].visible = included
        m.bgs[i].visible = included
        active = m.settingsInActions and i = m.idx and included
        if active
            if m.settingsActionFocus = invalid then m.settingsActionFocus = {}
            m.settingsActionFocus[m.categoryIdx.ToStr()] = i
        end if
        m.actionFrames[i].visible = active
        m.bgs[i].color = Tern(active, THEME_ACCENT(), "0x101F38FF")
        m.labels[i].color = Tern(active, "0xFFFFFFFF", "0xE2E8F0FF")
    end for
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press or m.top.visible <> true then return false
    ' El diálogo activo conserva las teclas hasta que se cierre.
    if m.confirmDlg <> invalid or m.pinDlg <> invalid then return false
    if m.settingsInActions
        if key = "left" or key = "back"
            m.settingsInActions = false
            HighlightSettings()
            return true
        end if
        if key = "up" or key = "down" or key = "OK" then return HandleSettingsActionKey(key, press)
        return false
    end if
    if key = "back" or key = "left"
        m.top.action = "close"
        return true
    end if
    if key = "up" or key = "down"
        nextCategory = m.categoryIdx + 1
        if key = "up" then nextCategory = m.categoryIdx - 1
        if nextCategory >= 0 and nextCategory < m.categoryLabels.Count()
            m.categoryIdx = nextCategory
            if m.storageSnapshot <> invalid and m.categoryIdx = 4 then RefreshSettingsStorage()
            m.status.text = ""
            HighlightSettings()
        end if
        return true
    end if
    if key = "right" or key = "OK"
        first = NextVisibleSettingsOption(m.labels, -1, 1, m.categoryIdx)
        if m.settingsActionFocus <> invalid
            remembered = m.settingsActionFocus[m.categoryIdx.ToStr()]
            if remembered <> invalid and remembered >= 0 and remembered < m.labels.Count()
                if m.labels[remembered].visible then first = remembered
            end if
        end if
        if first >= 0
            m.idx = first
            m.settingsInActions = true
            HighlightSettings()
        end if
        return true
    end if
    return false
end function
function HandleSettingsActionKey(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "back"
        m.top.action = "close"
        return true
    end if
    if key = "up" or key = "down"
        delta = 1
        if key = "up" then delta = -1
        nextIndex = NextVisibleSettingsOption(m.labels, m.idx, delta, m.categoryIdx)
        if nextIndex <> m.idx
            m.idx = nextIndex
            HighlightSettings()
        end if
        return true
    end if
    if key = "OK" then ActivateSetting() : return true
    return false
end function
sub ActivateSetting()
    if m.top.visible = false or m.confirmDlg <> invalid or m.pinDlg <> invalid then return
    if m.idx = 13
        OpenTemporaryCacheConfirmation()
    else if m.idx = 12
        ActivateVodResumeSetting()
    else if m.idx = 11
        ActivateVodQualitySetting()
    else if m.idx = 10
        ActivateScreenModeSetting()
    else if m.idx >= 7 and m.idx <= 9
        ActivateSubtitlePresentationSetting()
    else if m.idx = 6
        ActivateSeekIntervalSetting()
    else if m.idx = 5
        ActivateAudioLanguageSetting()
    else if m.idx = 4
        if m.categoryIdx <> 0 then return
        mode = VodNextEpisodeMode()
        nextMode = "off"
        if mode = "off" then nextMode = "auto"
        saved = SaveVodNextEpisodeMode(nextMode)
        if saved and VodNextEpisodeMode() = nextMode
            m.status.color = "0xA4DEFFFF"
            if nextMode = "auto"
                m.status.text = "El siguiente episodio comenzará automáticamente al terminar."
            else
                m.status.text = "No se iniciará el siguiente episodio automáticamente."
            end if
        else
            m.status.color = "0xFF5A6EFF"
            m.status.text = "No se pudo guardar la preferencia."
        end if
        m.labels[4].text = VodNextEpisodeOfferLabel()
    else if m.idx = 3
        ShowConnectionSnapshot(CreateObject("roDeviceInfo"))
        if m.connectionSnapshotAvailable
            m.status.color = "0xA4DEFFFF"
            m.status.text = "Estado de red de Roku actualizado."
        else
            m.status.color = "0xFFC83DFF"
            m.status.text = "No se pudo consultar el estado de red de Roku."
        end if
    else if m.idx = 0 and m.categoryIdx = 5
        OpenSettingsConfirmation("history", "Borrar historial", "¿Quieres borrar el historial y progreso de este contexto local? Se conservarán los favoritos y otros contextos.", "Sí, borrar historial")
    else if m.idx = 1 and m.categoryIdx = 5
        OpenSettingsConfirmation("favorites", "Vaciar favoritos multimedia", "¿Quieres vaciar los favoritos de películas, series y canales del contexto local vigente? Se conservarán otros contextos y el historial.", "Sí, vaciar favoritos")
    else if m.idx = 2 and not v4a10()
        OpenPin("create1", "Crear PIN +18", "Escribe un PIN numérico de 4 dígitos.")
    else if m.idx = 2
        OpenPin("current", "Cambiar PIN +18", "Escribe el PIN actual.")
    end if
end sub
function NextSettingsSeekInterval(seconds as Integer) as Integer
    if seconds = 10 then return 15
    if seconds = 15 then return 30
    if seconds = 30 then return 60
    return 10
end function

function SettingsSeekIntervalLabel(seconds as Integer) as String
    return "Intervalo de avance/retroceso: " + seconds.ToStr() + " s · OK: " + NextSettingsSeekInterval(seconds).ToStr() + " s"
end function

sub ActivateSeekIntervalSetting()
    if m.top.visible <> true or m.categoryIdx <> 0 or m.idx <> 6 then return
    nextSeconds = NextSettingsSeekInterval(SeekIntervalPreference())
    saved = SaveSeekIntervalPreference(nextSeconds)
    actual = SeekIntervalPreference()
    m.labels[6].text = SettingsSeekIntervalLabel(actual)
    if saved and actual = nextSeconds
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Intervalo guardado: " + actual.ToStr() + " s. Se aplica a la reproducción compatible."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar el intervalo de avance y retroceso."
    end if
end sub

function SettingsSubtitleSizeName(size as Integer) as String
    if size = 0 then return "Pequeño"
    if size = 2 then return "Grande"
    return "Mediano"
end function

function SettingsSubtitleOffsetText(offset as Float) as String
    halfSteps = Int(Abs(offset) * 2.0)
    value = Int(halfSteps / 2).ToStr()
    if halfSteps mod 2 = 1 then value = value + ".5"
    if offset < 0 then value = "-" + value
    if offset > 0 then value = "+" + value
    return value + " s"
end function

sub UpdateSubtitlePresentationLabels()
    size = SubtitleSizePreference()
    offset = SettingsSubtitleOffsetText(SubtitleOffsetPreference())
    nextSize = (size + 1) mod 3
    m.labels[7].text = "Tamaño externo: " + SettingsSubtitleSizeName(size) + " · OK: " + SettingsSubtitleSizeName(nextSize)
    m.labels[8].text = "Sincronía externa: " + offset + " · OK: -0.5 s"
    m.labels[9].text = "Sincronía externa: " + offset + " · OK: +0.5 s"
end sub

sub ActivateSubtitlePresentationSetting()
    if m.top.visible <> true or m.categoryIdx <> 1 or m.idx < 7 or m.idx > 9 then return
    saved = false
    if m.idx = 7
        nextSize = (SubtitleSizePreference() + 1) mod 3
        saved = SaveSubtitleSizePreference(nextSize)
        saved = saved and SubtitleSizePreference() = nextSize
    else
        currentOffset = SubtitleOffsetPreference()
        nextOffset = currentOffset + 0.5
        if m.idx = 8 then nextOffset = currentOffset - 0.5
        if nextOffset < -30.0 or nextOffset > 30.0
            m.status.color = "0xA4DEFFFF"
            m.status.text = "Límite de sincronía externa: " + SettingsSubtitleOffsetText(currentOffset) + "."
            UpdateSubtitlePresentationLabels()
            return
        end if
        saved = SaveSubtitleOffsetPreference(nextOffset)
        saved = saved and SubtitleOffsetPreference() = nextOffset
    end if
    UpdateSubtitlePresentationLabels()
    if saved
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Preferencia guardada para subtítulos externos."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar la preferencia de subtítulos externos."
    end if
end sub

function SettingsAudioLanguageLabel(mode as String) as String
    if mode = "spanish" then return "Audio preferido: Español si disponible · OK: Inglés"
    if mode = "english" then return "Audio preferido: Inglés si disponible · OK: Automático"
    return "Audio preferido: Automático (prioriza español) · OK: Español"
end function

sub ActivateAudioLanguageSetting()
    if m.top.visible <> true or m.categoryIdx <> 1 or m.idx <> 5 then return
    mode = AudioLanguagePreference()
    nextMode = "automatic"
    if mode = "automatic" then nextMode = "spanish"
    if mode = "spanish" then nextMode = "english"
    saved = SaveAudioLanguagePreference(nextMode)
    actual = AudioLanguagePreference()
    m.labels[5].text = SettingsAudioLanguageLabel(actual)
    if saved and actual = nextMode
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Preferencia guardada. Se aplica si hay una pista identificable."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar la preferencia de audio."
    end if
end sub

sub OnConfirmChoice(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.confirmDlg = invalid or not dlg.isSameNode(m.confirmDlg) then return
    action = m.confirmAction
    scope = m.confirmScope
    scene = m.top.GetScene()
    accepted = false
    if scene <> invalid and scene.dialog <> invalid then accepted = scene.dialog.IsSameNode(dlg) and dlg.wasClosed <> true and event.GetData() = 1
    CloseConfirm(dlg)
    if m.top.visible <> true or not accepted then return
    if not IsWatchScope(scope) or scope <> CurrentWatchScope()
        ' La confirmación se consumió: explicar la cancelación sin revelar
        ' el contexto anterior ni alterar los datos del contexto nuevo.
        if m.confirmDlg = invalid and m.pinDlg = invalid and m.status <> invalid
            m.status.color = "0xFFC83DFF"
            m.status.text = "El contexto local cambió o no está disponible. No se eliminaron datos."
        end if
        return
    end if
    if action = "favorites"
        ClearLocalFavorites()
    else if action = "history"
        ClearLocalHistory()
    else if action = "temporaryCache"
        if m.categoryIdx <> 4 then return
        m.cacheClearScope = scope
        m.top.action = "temporaryCacheClear"
    end if
end sub
sub OnConfirmClosed(event as Object)
    if event.GetData() <> true then return
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.confirmDlg = invalid or not dlg.isSameNode(m.confirmDlg) then return
    CloseConfirm(dlg)
end sub
sub CloseConfirm(dlg as Object)
    m.confirmDlg = invalid
    m.confirmAction = ""
    m.confirmScope = invalid
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    scene = m.top.GetScene()
    restoreFocus = true
    if scene <> invalid and scene.dialog <> invalid
        restoreFocus = scene.dialog.IsSameNode(dlg)
        if restoreFocus then scene.dialog = invalid
    end if
    dlg.close = true
    if m.top.visible = true and restoreFocus then m.top.SetFocus(true)
end sub
sub ClearLocalHistory()
    reg = CreateObject("roRegistrySection", "jglcustoms")
    scope = CurrentWatchScope()
    if ClearScopedCollections(reg, [{key:"historyScopedV1",field:"_historyScope"},{key:"watchProgress",field:"scope"}], scope)
        m.status.color = "0x34D399FF"
        m.status.text = "Historial y progreso locales eliminados. Favoritos conservados."
        if m.storageSnapshot <> invalid and m.categoryIdx = 4 then RefreshSettingsStorage()
        m.top.action = "historyCleared"
    else
        m.status.color = "0xFF5A6EFF" : m.status.text = "No se pudo eliminar el historial local."
    end if
end sub
sub ClearLocalFavorites()
    reg = CreateObject("roRegistrySection", "jglcustoms")
    scope = CurrentWatchScope()
    if ClearScopedCollections(reg, [{key:"favoritesScopedV1",field:"scope"}], scope)
        m.status.color = "0x34D399FF"
        m.status.text = "Favoritos del contexto local eliminados."
        if m.storageSnapshot <> invalid and m.categoryIdx = 4 then RefreshSettingsStorage()
        m.top.action = "favoritesCleared"
    else
        m.status.color = "0xFF5A6EFF" : m.status.text = "No se pudo vaciar la lista de favoritos."
    end if
end sub
function PrepareScopedRemoval(reg as Object, collection as Object, scope as String) as Dynamic
    key = collection.key
    if not reg.Exists(key) then return {key:key,changed:false,existed:false}
    raw = reg.Read(key)
    if Type(raw) <> "String" and Type(raw) <> "roString" then return invalid
    limit = 32768
    if key = "watchProgress" then limit = 8192
    if Len(raw) > limit then return invalid
    data = ParseJSON(raw)
    if Type(data) <> "roArray" then return invalid
    out = []
    seen = {}
    for each row in data
        owns = false
        if key = "favoritesScopedV1"
            if Type(row) <> "roAssociativeArray" then return invalid
            if not IsWatchScope(row.scope) or Type(row.items) <> "roArray" then return invalid
            if row.DoesExist("vodItems") and Type(row.vodItems) <> "roArray" then return invalid
            if seen.DoesExist(row.scope) then return invalid
            seen[row.scope] = true
        end if
        if Type(row) = "roAssociativeArray"
            owner = row[collection.field]
            owns = IsWatchScope(owner) and owner = scope
            if key = "historyScopedV1"
                continueOwner = row._homeContinueScope
                if IsWatchScope(continueOwner) and continueOwner = scope and not owns then return invalid
                if owns and continueOwner <> invalid
                    if not IsWatchScope(continueOwner) or continueOwner <> scope then return invalid
                end if
            end if
        end if
        if not owns then out.Push(row)
    end for
    if out.Count() = data.Count() then return {key:key,changed:false,existed:true,original:raw}
    return {key:key,changed:true,original:raw,encoded:FormatJson(out)}
end function

function ScopedRemovalMatches(reg as Object, plan as Object, raw as String) as Boolean
    return reg.Exists(plan.key) and reg.Read(plan.key) = raw
end function

function RecoverScopedRemoval(reg as Object, scope as String) as Boolean
    pending = m.settingsStorageRecovery
    if pending = invalid then return true
    if pending.scope <> scope or CurrentWatchScope() <> scope then return false
    ' No sobrescribir datos ajenos ni confirmar una colección provisional.
    for each plan in pending.plans
        if not ScopedRemovalMatches(reg,plan,plan.original) and not ScopedRemovalMatches(reg,plan,plan.encoded) then return false
    end for
    for each plan in pending.plans
        if CurrentWatchScope() <> scope then return false
        if not ScopedRemovalMatches(reg,plan,plan.original)
            if not reg.Write(plan.key,plan.original) then return false
            if not ScopedRemovalMatches(reg,plan,plan.original) then return false
        end if
    end for
    if CurrentWatchScope() <> scope or not reg.Flush() then return false
    for each plan in pending.plans
        if not ScopedRemovalMatches(reg,plan,plan.original) then return false
    end for
    if CurrentWatchScope() <> scope then return false
    m.settingsStorageRecovery = invalid
    return true
end function

function UnchangedScopedCollectionsMatch(reg as Object, plans as Object) as Boolean
    for each plan in plans
        if reg.Exists(plan.key) <> plan.existed then return false
        if plan.existed and not ScopedRemovalMatches(reg,plan,plan.original) then return false
    end for
    return true
end function

function ClearScopedCollections(reg as Object, collections as Object, scope as Dynamic) as Boolean
    if reg = invalid or not IsWatchScope(scope) or CurrentWatchScope() <> scope then return false
    if not RecoverScopedRemoval(reg,scope) then return false
    plans = []
    unchanged = []
    for each collection in collections
        plan = PrepareScopedRemoval(reg,collection,scope)
        if plan = invalid then return false
        if plan.changed
            plans.Push(plan)
        else
            unchanged.Push(plan)
        end if
    end for
    if CurrentWatchScope() <> scope then return false
    ' Si no hay escritura, sólo confirmar la instantánea. No crear recuperación ficticia.
    if plans.Count() = 0
        if not UnchangedScopedCollectionsMatch(reg,unchanged) then return false
        return CurrentWatchScope() = scope
    end if
    m.settingsStorageRecovery = {scope:scope,plans:plans}
    accepted = true
    for each plan in plans
        if CurrentWatchScope() <> scope or not ScopedRemovalMatches(reg,plan,plan.original)
            accepted = false
            exit for
        end if
        if not reg.Write(plan.key,plan.encoded) or not ScopedRemovalMatches(reg,plan,plan.encoded)
            accepted = false
            exit for
        end if
    end for
    if accepted then accepted = CurrentWatchScope() = scope
    if accepted then accepted = reg.Flush()
    if accepted
        for each plan in plans
            if not ScopedRemovalMatches(reg,plan,plan.encoded) then accepted = false
        end for
    end if
    if accepted
        ' Una colección que no requería escritura también pertenece al borrado.
        ' No confirmar si apareció un nuevo valor durante el intento.
        accepted = UnchangedScopedCollectionsMatch(reg,unchanged)
    end if
    if accepted then accepted = CurrentWatchScope() = scope
    if not accepted
        RecoverScopedRemoval(reg,scope)
        return false
    end if
    m.settingsStorageRecovery = invalid
    return true
end function

sub OpenPin(stage as String, title as String, message as String)
    if m.top.visible <> true or m.pinDlg <> invalid or m.confirmDlg <> invalid then return
    wait = v4a13()
    if wait > 0
        m.firstPin = ""
        m.status.color = "0xFF5A6EFF" : m.status.text = "Demasiados intentos. Espera " + wait.ToStr() + " segundos."
        return
    end if
    scene = m.top.GetScene()
    if scene = invalid then return
    if scene.dialog <> invalid then return
    dlg = CreateObject("roSGNode", "PinDialog")
    if scene = invalid or dlg = invalid
        m.firstPin = ""
        m.status.color = "0xFF5A6EFF" : m.status.text = "No se pudo abrir el control parental."
        return
    end if
    dlg.title = title : dlg.message = message : dlg.buttons = ["Aceptar", "Cancelar"]
    m.pinStage = stage : m.pinDlg = dlg
    if not dlg.ObserveField("buttonSelected", "OnSettingsPinButton") or not dlg.ObserveField("wasClosed", "OnSettingsPinClosed")
        m.firstPin = ""
        CloseSettingsPin(dlg)
        m.status.color = "0xFF5A6EFF" : m.status.text = "No se pudo abrir el control parental."
        return
    end if
    scene.dialog = dlg
end sub
sub OnSettingsPinButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    scene = m.top.GetScene()
    ownsScene = false
    if scene <> invalid and scene.dialog <> invalid then ownsScene = scene.dialog.IsSameNode(dlg)
    if event.GetData() <> 0 or m.top.visible <> true or not ownsScene or dlg.wasClosed = true
        m.firstPin = ""
        CloseSettingsPin(dlg)
        return
    end if
    pin = SafeStr(dlg.pin)
    if Len(pin) <> 4
        SettingsPinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        return
    end if
    stage = m.pinStage
    if stage = "current"
        if v4a12(pin)
            if not v4a15()
                msg = "No se pudo verificar el control de intentos."
                m.status.color = "0xFF5A6EFF" : m.status.text = msg
                SettingsPinScheduleReset(dlg, msg)
                return
            end if
            CloseSettingsPin(dlg)
            OpenPin("new1", "PIN nuevo", "Escribe el PIN nuevo de 4 dígitos.")
        else
            wait = v4a14()
            m.status.color = "0xFF5A6EFF"
            if wait > 0
                msg = "Demasiados intentos. Espera " + wait.ToStr() + " segundos."
                m.status.text = msg
            else
                msg = "PIN incorrecto. Inténtalo nuevamente."
                m.status.text = msg
            end if
            SettingsPinScheduleReset(dlg, msg)
        end if
        return
    end if
    CloseSettingsPin(dlg)
    if stage = "create1" or stage = "new1"
        m.firstPin = pin
        OpenPin(Tern(stage = "create1", "create2", "new2"), "Confirmar PIN +18", "Repite el PIN nuevo.")
    else if stage = "create2" or stage = "new2"
        if pin <> m.firstPin
            m.firstPin = "" : m.status.color = "0xFF5A6EFF" : m.status.text = "Los PIN no coinciden. Inténtalo nuevamente."
            OpenPin(Tern(stage = "create2", "create1", "new1"), "PIN +18", "Escribe nuevamente el PIN nuevo.")
        else if v4a11(pin)
            m.firstPin = ""
            if v4a15()
                m.status.color = "0x34D399FF" : m.status.text = "PIN +18 guardado correctamente."
            else
                m.status.color = "0xFF5A6EFF" : m.status.text = "PIN guardado; no se pudo verificar el control de intentos."
            end if
            RefreshParentalOptions()
        else
            m.firstPin = ""
            m.status.color = "0xFF5A6EFF" : m.status.text = "No se pudo guardar el PIN."
        end if
    end if
end sub
sub RefreshParentalOptions()
    m.labels[2].text = Tern(v4a10(), "Cambiar PIN +18", "Configurar PIN +18")
    HighlightSettings()
end sub
sub OnSettingsPinClosed(event as Object)
    if event.GetData() <> true then return
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    m.firstPin = ""
    CloseSettingsPin(dlg)
end sub
sub CloseSettingsPin(dlg as Object)
    m.pinDlg = invalid
    m.pinStage = ""
    RetireSettingsPinReset()
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    scene = m.top.GetScene()
    restoreFocus = true
    if scene <> invalid and scene.dialog <> invalid
        restoreFocus = scene.dialog.IsSameNode(dlg)
        if restoreFocus then scene.dialog = invalid
    end if
    dlg.close = true
    if m.top.visible = true and restoreFocus then m.top.SetFocus(true)
end sub
sub RetireSettingsPinReset()
    timer = m.pinResetTimer
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.pinResetMessage = ""
    if timer <> invalid
        timer.UnobserveField("fire")
        timer.control = "stop"
    end if
end sub
sub SettingsPinScheduleReset(dlg as Object, message as String)
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    RetireSettingsPinReset()
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid
        dlg.message = message
        return
    end if
    timer.duration = 0.05 : timer.repeat = false
    if not timer.ObserveField("fire", "OnSettingsPinResetFire")
        timer.UnobserveField("fire")
        dlg.message = message
        return
    end if
    m.pinResetDlg = dlg : m.pinResetMessage = message
    m.pinResetTimer = timer
    timer.control = "start"
end sub
sub OnSettingsPinResetFire(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.pinResetTimer = invalid then return
    if not timer.IsSameNode(m.pinResetTimer) then return
    dlg = m.pinResetDlg
    message = m.pinResetMessage
    RetireSettingsPinReset()
    if m.top.visible <> true then return
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    scene = m.top.GetScene()
    if scene = invalid or scene.dialog = invalid then return
    if not scene.dialog.IsSameNode(dlg) or dlg.wasClosed = true then return
    dlg.message = message
    dlg.messageColor = "0xFF5A6EFF"
    dlg.pin = ""
    dlg.pinPadFocused = true
    if dlg.pinPad <> invalid then dlg.pinPad.SetFocus(true)
end sub

function SettingsScreenModeLabel(index as Integer) as String
    formats = ScreenFormats()
    if index < 0 or index >= formats.Count() then index = 0
    nextIndex = (index + 1) mod formats.Count()
    return "Formato: " + formats[index].name + " · OK: " + formats[nextIndex].name
end function

sub ActivateScreenModeSetting()
    if m.top.visible <> true or m.categoryIdx <> 2 or m.idx <> 10 then return
    target = (ScreenModePreference() + 1) mod ScreenFormats().Count()
    saved = SaveScreenModePreference(target)
    actual = ScreenModePreference()
    m.labels[10].text = SettingsScreenModeLabel(actual)
    if saved and actual = target
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Formato guardado para reproducción a pantalla completa."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar el formato de pantalla."
    end if
end sub

function SettingsVodQualityLabel(mode as String) as String
    title = "Automática"
    if mode <> "automatic" then title = mode + "p"
    return "Calidad inicial VOD: " + title
end function

sub ActivateVodQualitySetting()
    if m.top.visible = false or m.categoryIdx <> 0 then return
    modes = VodQualityModes()
    current = VodQualityPreference()
    nextMode = "automatic"
    for index = 0 to modes.Count() - 1
        if modes[index] = current then nextMode = modes[(index + 1) mod modes.Count()]
    end for
    if SaveVodQualityPreference(nextMode)
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Preferencia guardada; sujeta a variantes y capacidad de Roku."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar la calidad preferida."
    end if
    m.labels[11].text = SettingsVodQualityLabel(VodQualityPreference())
end sub

function SettingsVodResumeLabel(mode as String) as String
    title = "Continuar viendo"
    if mode = "start" then title = "Desde el principio"
    return "Primera opción al retomar: " + title
end function

sub ActivateVodResumeSetting()
    if m.top.visible = false or m.categoryIdx <> 0 then return
    mode = "resume"
    if VodResumePreference() = "resume" then mode = "start"
    if SaveVodResumePreference(mode)
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Preferencia guardada; siempre se pedirá confirmar."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar la preferencia para retomar."
    end if
    m.labels[12].text = SettingsVodResumeLabel(VodResumePreference())
end sub

sub OpenTemporaryCacheConfirmation()
    if m.top.visible <> true or m.categoryIdx <> 4 or m.idx <> 13 or m.confirmDlg <> invalid then return
    OpenSettingsConfirmation("temporaryCache", "Limpiar caché temporal", "Se eliminarán resultados y detalles guardados para reutilización. Se conservan la vista actual, historial, favoritos, progreso y preferencias.", "Sí, limpiar")
end sub

sub OpenSettingsConfirmation(action as String, title as String, message as String, confirmLabel as String)
    if m.top.visible <> true or m.confirmDlg <> invalid or m.pinDlg <> invalid then return
    scope = CurrentWatchScope()
    scene = m.top.GetScene()
    m.status.color = "0xFF5A6EFF"
    if not IsWatchScope(scope) or scene = invalid
        m.status.text = "No se pudo abrir la confirmación."
        return
    end if
    if scene.dialog <> invalid then return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid
        m.status.text = "No se pudo abrir la confirmación."
        return
    end if
    dlg.title = title
    dlg.message = [message]
    ' StandardDialog enfoca el primer botón inicialmente; cancelar precede a confirmar.
    dlg.buttons = ["Cancelar", confirmLabel]
    m.confirmScope = scope
    m.confirmAction = action
    m.confirmDlg = dlg
    if not dlg.ObserveField("buttonSelected", "OnConfirmChoice") or not dlg.ObserveField("wasClosed", "OnConfirmClosed")
        CloseConfirm(dlg)
        m.status.text = "No se pudo abrir la confirmación."
        return
    end if
    scene.dialog = dlg
end sub

function TakeTemporaryCacheRequest() as Dynamic
    scope = m.cacheClearScope
    m.cacheClearScope = invalid
    if m.top.visible <> true or m.categoryIdx <> 4 or not IsWatchScope(scope) or scope <> CurrentWatchScope() then return invalid
    return scope
end function

sub ShowTemporaryCacheResult(result as Dynamic)
    if m.top.visible <> true or m.categoryIdx <> 4 then return
    if result = "cleared"
        if m.storageSnapshot <> invalid then RefreshSettingsStorage()
        m.status.color = "0xA4DEFFFF"
        m.status.text = "Caché temporal eliminada. La vista actual se conserva."
    else if result = "busy"
        m.status.color = "0xFFC83DFF"
        m.status.text = "Hay una solicitud en curso. Intenta de nuevo."
    else
        m.status.color = "0xFF5A6EFF"
        m.status.text = "No se pudo confirmar la limpieza de caché."
    end if
end sub

sub SetRuntimeDiagnostic(observation as Dynamic)
    if m.top.visible <> true then return
    m.top.FindNode("runtimeDiagnostic").text = BuildSettingsRuntimeText(observation)
end sub
