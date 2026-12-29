function LangName(value as String) as String
    return value
end function
function HasFixtureField(field as String) as Boolean
    return false
end function
sub FlashAV(value as String)
    m.fixtureNotice = value
end sub
sub LoadSub(value as String)
    m.loadedSubtitles = m.loadedSubtitles + 1
end sub
sub SubOff()
end sub
sub RetireVodSelection()
    m.probeTask = invalid
end sub
sub UpdateVodOsdMeta()
end sub
sub StartMenuFixture()
    ResetVodPortal()
    m.top.vodContentId = "fixture-title"
    m.video = { position:0, HasField:HasFixtureField }
    m.vodSubs = []
    m.subLangIdx = -1
    m.nativeSubTrack = ""
    m.vodVariantIdx = 0
    m.loadedSubtitles = 0
    m.vodDuration = 0
    m.manualAudioSet = false
    m.probeTask = invalid
end sub
sub Main()
    m.failures = 0
    StartMenuFixture()
    first = Variant("H.264/AVC")
    first.mediaCode = "first"
    second = Variant("H.264/AVC")
    second.mediaCode = "second"
    subtitle = { lang:"spa", url:"fixture.srt" }
    license = { variants:[first, second], subs:[subtitle], duration:90 }
    slb = { cdn_list:[{ tag:"vod", main_addr:"source.invalid", url_list:[{ url:"fixture-cdn", tag:"free" }] }] }
    OnVodLicResp(VodPortalNotice(m.licTask, license))
    quality = GetQualityChoices()
    check_value("Provisional license cannot expose an executable quality", true, quality[0].kind <> "variant")
    check_value("Provisional license cannot expose an external caption", 1, GetSubChoices().Count())
    OnVodSlbResp(VodPortalNotice(m.slbTask, slb))
    check_value("Current pair prepares a route without changing title", true, m.directCalls = 1 and m.vodVariants[0].urls.Count() > 0 and m.top.vodContentId = "fixture-title")
    m.probeTask = VodPortalTask("active-probe")
    check_value("Pending probe hides a second quality selection", true, GetQualityChoices()[0].kind <> "variant")
    check_value("Pending probe hides external captions until installed", 1, GetSubChoices().Count())
    target = 0
    if m.vodVariantIdx = 0 then target = 1
    ApplyAudioChoice({ kind:"variant", varIdx:target, label:"fixture" })
    check_value("Stale manual choice cannot supersede a pending probe", true, m.directCalls = 1 and not m.manualAudioSet)
    ApplySubChoice({ kind:"srt", idx:0, url:"fixture.srt", label:"fixture" })
    check_value("Stale subtitle choice cannot start a pending download", 0, m.loadedSubtitles)
    m.probeTask = invalid
    check_value("After probe, routable qualities and current captions become visible", true, GetQualityChoices()[0].kind = "variant" and GetSubChoices().Count() = 2 and m.vodDuration = 90)
    target = 0
    if m.vodVariantIdx = 0 then target = 1
    previous = m.directCalls
    ApplyAudioChoice({ kind:"variant", varIdx:target, label:"fixture" })
    check_value("An audio variant cannot replace the installed title route", true, m.directCalls = previous and not m.manualAudioSet and m.top.vodContentId = "fixture-title")
    if CheckVodTitleRecovery() then CharacterizeNewVodTitle()
    if CheckSameVodRetry() then CharacterizeSameVodTitle()
    if CheckVodProgressRetry() then CharacterizeProgressRetry()
    if CheckBoundedVodRetry() then CharacterizeBoundedRetry()
    if CheckManualVodRetry() then CharacterizeManualRetry()
    if CheckPendingBridgeCaptions()
        m.loadedSubtitles = 0
        m.subLangIdx = -1
        m.bridgeTask = VodPortalTask("bridge-session")
        check_value("Pending Bridge session does not expose title captions", 1, GetSubChoices().Count())
        ApplySubChoice({kind:"srt",idx:0,url:"fixture.srt",label:"fixture"})
        check_value("An old menu choice cannot fetch captions before Bridge installs", true, m.loadedSubtitles = 0 and m.subLangIdx = -1)
        m.loadedSubtitles = 0
        m.bridgeTask = invalid
        m.vodSourceInstalled = true
        ApplySubChoice({kind:"srt",idx:0,url:"fixture.srt",label:"fixture"})
        check_value("Installed session can still select the title caption", true, m.loadedSubtitles = 1 and m.subLangIdx = 0)
    end if
    if CheckManualTrackOwnership() then CheckStaleManualTracks()
    if CheckCaptionSourceOwner() then CheckPendingCaptionSourceOwnership()
    if CheckPendingVodMenu() then CheckTransitionQualityAndAudio()
    if CheckVariantCompatibility() then CheckQualityCompatibility()
    if CheckVariantSwitchOwnership() then CheckQualitySwitchOwnership()
    print "FAILURES="; m.failures
end sub

sub PlayVodUrlAt(index as Integer)
    ' El límite de lanzamiento productivo retiraría el sondeo pendiente.
    m.fixtureLaunches++
    m.probeTask = invalid
end sub

sub CheckStaleManualTracks()
    m.video.audioTrack = "current"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.probeTask = VodPortalTask("alternate-probe")
    m.manualAudioSet = false
    m.fixtureLaunches = 0
    m.tsSelectable = true
    m.vodTargetAudioIdx = -1
    ApplyAudioChoice({kind:"native",trackId:"retired", label:"Español"})
    check_value("A stale native choice cannot change audio before the source is installed", true, m.video.audioTrack = "current" and not m.manualAudioSet)
    m.manualAudioSet = false
    ApplyAudioChoice({kind:"tsidx",idx:1,label:"Español"})
    check_value("A stale TS choice cannot revoke an alternate probe or start playback", true, m.probeTask <> invalid and m.fixtureLaunches = 0 and m.vodTargetAudioIdx = -1 and not m.manualAudioSet)
    m.probeTask = invalid
    m.manualAudioSet = false
    m.vodFallbackTimer = {control:"start"}
    m.video.audioTrack = "current"
    ApplyAudioChoice({kind:"native",trackId:"retired",label:"Español"})
    check_value("A stale native choice cannot change the renderer while fallback is scheduled", true, m.video.audioTrack = "current" and not m.manualAudioSet)
    m.vodFallbackTimer = invalid
    m.vodSourceInstalled = true
    m.manualAudioSet = false
    m.video.availableAudioTracks = [{Track:"owned"}]
    ApplyAudioChoice({kind:"native",trackId:"owned",label:"Español"})
    check_value("The installed renderer still accepts a native choice", true, m.video.audioTrack = "owned" and m.manualAudioSet)
    m.fixtureLaunches = 0
    m.manualAudioSet = false
    m.tsAudioTracks = [{idx:0,lang:"eng"},{idx:1,lang:"fra"},{idx:2,lang:"spa"}]
    ApplyAudioChoice({kind:"tsidx",idx:2,label:"Español"})
    check_value("A current TS choice still requests its route with the chosen index", true, m.fixtureLaunches = 1 and m.vodTargetAudioIdx = 2 and m.manualAudioSet)
end sub

function FixtureNativeCaptionField(field as String) as Boolean
    return m.DoesExist(field)
end function

sub CheckPendingCaptionSourceOwnership()
    m.osdMode = "vod"
    m.vodSourceInstalled = false
    m.vodIgnoreTerminal = true
    m.vodFallbackTimer = {control:"start"}
    m.probeTask = invalid
    m.nativeSubTrack = ""
    m.subLangIdx = -1
    m.loadedSubtitles = 0
    m.vodSubs = [{lang:"spa",url:"active.srt"}]
    m.video = {availableSubtitleTracks:[{Track:"old-caption",Language:"spa"}], subtitleTrack:"", globalCaptionMode:"Off", HasField:FixtureNativeCaptionField}
    check_value("Pending source offers only Off despite an earlier renderer roster", 1, GetSubChoices().Count())
    ApplySubChoice({kind:"native",trackId:"old-caption",label:"Español"})
    check_value("A stale native caption cannot change the previous renderer", true, m.video.subtitleTrack = "" and m.video.globalCaptionMode = "Off" and m.nativeSubTrack = "")
    ApplySubChoice({kind:"srt",url:"active.srt",idx:0,label:"Español"})
    check_value("Pending alternate cannot start a stale external caption", 0, m.loadedSubtitles)
    m.vodFallbackTimer = invalid
    m.vodSourceInstalled = true
    m.video.availableSubtitleTracks = [{Track:"new-caption",Language:"spa"}]
    rows = GetSubChoices()
    ApplySubChoice(rows[2])
    check_value("Installed source keeps both caption options and selects its native ID", true, rows.Count() = 3 and m.video.subtitleTrack = "new-caption" and m.nativeSubTrack = "new-caption")
    m.vodFallbackTimer = {control:"start"}
    ApplySubChoice({kind:"off"})
    check_value("An explicit Off remains available while the source changes", true, m.video.subtitleTrack = "" and m.video.globalCaptionMode = "Off" and m.nativeSubTrack = "")
end sub

sub CheckTransitionQualityAndAudio()
    StartMenuFixture()
    m.menuMode = "vod"
    m.screenModeIdx = 0
    m.subSizeIdx = 0
    m.subOffset = 0
    m.vodVariants = [{mediaCode:"high", height:1080}, {mediaCode:"low", height:720}]
    m.vodVariantIdx = 0
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.probeTask = VodPortalTask("replacement")
    m.slbTask = invalid
    m.licTask = invalid
    q = GetQualityChoices()
    a = GetAudioChoices()
    check_value("A pending replacement cannot assert that one quality is available", true, q.Count() = 1 and q[0].kind = "pending" and q[0].label = "Actualizando calidad…")
    check_value("The audio list does not call a pending inventory the default", true, a.Count() = 1 and a[0].kind = "pending" and a[0].label = "Actualizando pistas…")
    rows = BuildPlayerMenuRows()
    check_value("The main rows present the same pending quality and audio labels", true, rows[1].val = "Actualizando calidad…" and rows[2].val = "Actualizando pistas…")
    m.probeTask = invalid
    m.vodSourceInstalled = true
    m.playbackUiState = "loading"
    check_value("Installing content is not completion of the menu inventory", true, GetQualityChoices()[0].kind = "pending" and GetAudioChoices()[0].kind = "pending")
    m.playbackUiState = "playing"
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    q = GetQualityChoices()
    check_value("Two current variants reappear with their true cardinality", true, q.Count() = 2 and q[0].kind = "variant" and Instr(1, q[0].label, "Única disponible") = 0)
    m.vodVariants = [{mediaCode:"high", height:1080}]
    q = GetQualityChoices()
    a = GetAudioChoices()
    check_value("A settled single variant and native default still retain their labels", true, q.Count() = 1 and Instr(1, q[0].label, "Única disponible") > 0 and a[0].label = "Por defecto")
end sub

sub CheckQualityCompatibility()
    StartMenuFixture()
    m.slbTask = invalid
    m.licTask = invalid
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.playbackUiState = "playing"
    m.hardwareInfo = {model:"3930RW", avc:true, avc1080:true, hevc:true, hevcMain4k:false}
    m.vodVariants = [
        {mediaCode:"hevc-4k", codec:"H.265/HEVC", height:2160},
        {mediaCode:"avc-hd", codec:"H.264/AVC", height:1080},
        {mediaCode:"unknown-hd", codec:"", height:1080}
    ]
    m.vodVariantIdx = 1
    q = GetQualityChoices()
    foundBlocked = false
    foundAvc = false
    foundUnknown = false
    for each row in q
        if row.kind = "variant" and row.varIdx = 0 then foundBlocked = true
        if row.kind = "variant" and row.varIdx = 1 and row.active then foundAvc = true
        if row.kind = "variant" and row.varIdx = 2 and not row.active and Instr(1, row.label, "Códec sin confirmar") > 0 then foundUnknown = true
    end for
    check_value("A known incompatible 4K codec and height are not selectable", false, foundBlocked)
    check_value("AVC keeps the active row and its original index", true, foundAvc)
    check_value("Unknown codec is selectable without a compatibility claim", true, foundUnknown)
    m.vodVariants = [{mediaCode:"hevc-4k", codec:"H.265/HEVC", height:2160}]
    m.vodVariantIdx = 0
    q = GetQualityChoices()
    check_value("A fully rejected list has no default or selected variant", true, q.Count() = 1 and q[0].kind <> "variant" and not q[0].active and Instr(1, q[0].label, "Única disponible") = 0)
    m.hardwareInfo = invalid
    q = GetQualityChoices()
    check_value("A known codec without device evidence remains selectable and marked", true, q.Count() = 1 and q[0].kind = "variant" and Instr(1, q[0].label, "Compatibilidad sin confirmar") > 0)
    if CheckQualitySummary()
        m.hardwareInfo = {model:"3930RW"}
        q = GetQualityChoices()
        check_value("The main quality row does not imply automatic compatibility", "Sin opciones compatibles", ActiveLabelOf(q, "Automática"))
    end if
end sub

sub CheckQualitySwitchOwnership()
    StartMenuFixture()
    m.slbTask = invalid
    m.licTask = invalid
    m.hardwareInfo = { model:"3930RW", avc:true, hevc:true }
    m.vodVariants = [
        {mediaCode:"avc-sd", codec:"H.264/AVC", height:720},
        {mediaCode:"hevc-uhd", codec:"H.265/HEVC", height:2160},
        {mediaCode:"avc-hd", codec:"H.264/AVC", height:1080}
    ]
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.playbackUiState = "playing"
    m.video = {position:91, control:"play"}
    m.pendingVodSeek = 38
    q = GetQualityChoices()
    row = q[0]
    check_value("Capture an eligible AVC quality before the source retires", true, row.kind = "variant" and row.varIdx = 2)
    m.fixtureNotice = ""
    m.vodFallbackTimer = {control:"start"}
    m.vodSourceInstalled = false
    m.vodIgnoreTerminal = true
    m.playbackUiState = "recovering"
    ApplySubItemChoice("quality", row)
    check_value("A stale quality row cannot replace pending fallback or its seek", true, m.vodVariantIdx = 0 and m.video.control = "play" and m.pendingVodSeek = 38 and m.directCalls = 0 and m.fixtureNotice = "")
    m.vodVariantIdx = 0
    m.video.control = "play"
    m.directCalls = 0
    m.pendingVodSeek = 38
    ApplyAudioChoice({kind:"variant", varIdx:row.varIdx, label:"Audio de variante"})
    check_value("The audio variant entry respects the same pending owner", true, m.vodVariantIdx = 0 and m.video.control = "play" and m.pendingVodSeek = 38 and m.directCalls = 0 and not m.manualAudioSet)
    m.vodVariantIdx = 0
    m.directCalls = 0
    m.vodFallbackTimer = invalid
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.playbackUiState = "playing"
    ApplySubItemChoice("quality", GetQualityChoices()[0])
    check_value("An installed source can still change to the selected AVC and preserve its position", true, m.vodVariantIdx = 2 and m.directCalls = 1 and m.video.control = "stop" and m.pendingVodSeek = 91)
end sub
