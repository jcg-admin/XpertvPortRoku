function LangName(value as String) as String
    return value
end function
function HasFixtureField(field as String) as Boolean
    return false
end function
sub FlashAV(value as String)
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
    check_value("Provisional license cannot expose an executable quality", "none", quality[0].kind)
    check_value("Provisional license cannot expose an external caption", 1, GetSubChoices().Count())
    OnVodSlbResp(VodPortalNotice(m.slbTask, slb))
    check_value("Current pair prepares a route without changing title", true, m.directCalls = 1 and m.vodVariants[0].urls.Count() > 0 and m.top.vodContentId = "fixture-title")
    m.probeTask = VodPortalTask("active-probe")
    check_value("Pending probe hides a second quality selection", "none", GetQualityChoices()[0].kind)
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
    check_value("Current manual audio still switches and preserves title", true, m.directCalls = previous + 1 and m.manualAudioSet and m.top.vodContentId = "fixture-title")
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
        ApplySubChoice({kind:"srt",idx:0,url:"fixture.srt",label:"fixture"})
        check_value("Installed session can still select the title caption", true, m.loadedSubtitles = 1 and m.subLangIdx = 0)
    end if
    if CheckManualTrackOwnership() then CheckStaleManualTracks()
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
    ApplyAudioChoice({kind:"native",trackId:"owned",label:"Español"})
    check_value("The installed renderer still accepts a native choice", true, m.video.audioTrack = "owned" and m.manualAudioSet)
    m.fixtureLaunches = 0
    m.manualAudioSet = false
    ApplyAudioChoice({kind:"tsidx",idx:2,label:"Español"})
    check_value("A current TS choice still requests its route with the chosen index", true, m.fixtureLaunches = 1 and m.vodTargetAudioIdx = 2 and m.manualAudioSet)
end sub
