sub init()
    m.videoFrame  = m.top.FindNode("videoFrame")
    m.video       = m.top.FindNode("video")
    m.playerBg    = m.top.FindNode("playerBg")
    m.playerMenu  = m.top.FindNode("playerMenu")
    m.spinner     = m.top.FindNode("spinner")
    m.playbackStatus = m.top.FindNode("playbackStatus")
    m.vodBufferingLabel = m.top.FindNode("vodBufferingLabel")
    m.osd         = m.top.FindNode("osd")
    m.liveOsd     = m.top.FindNode("liveOsd")
    m.liveNavigationHints = m.top.FindNode("liveNavigationHints")
    OnLiveNavigationAvailable()
    m.liveOsdLogo = m.top.FindNode("liveOsdLogo")
    m.liveOsdTitle = m.top.FindNode("liveOsdTitle")
    m.liveOsdCategory = m.top.FindNode("liveOsdCategory")
    m.liveStatus = m.top.FindNode("liveStatus")
    m.liveStatusLabel = m.top.FindNode("liveStatusLabel")
    m.osdTitle    = m.top.FindNode("osdTitle")
    m.osdProgram  = m.top.FindNode("osdProgram")
    m.osdLogo     = m.top.FindNode("osdLogo")
    m.osdCategory = m.top.FindNode("osdCategory")
    m.osdClock    = m.top.FindNode("osdClock")
    m.osdChNumber = m.top.FindNode("osdChNumber")
    m.liveBadge   = m.top.FindNode("liveBadge")
    m.liveBadgeLbl= m.top.FindNode("liveBadgeLbl")
    m.directoBadge= m.top.FindNode("directoBadge")
    m.directoLbl  = m.top.FindNode("directoLbl")
    m.progressFill= m.top.FindNode("progressFill")
    m.progressKnob= m.top.FindNode("progressKnob")
    m.progressKnobHalo = m.top.FindNode("progressKnobHalo")
    m.vodCoverPoster = m.top.FindNode("vodCoverPoster")
    m.vodTopQualLbl  = m.top.FindNode("vodTopQualLbl")
    m.vodAudioPillLbl= m.top.FindNode("vodAudioPillLbl")
    m.vodSeekBackHint = m.top.FindNode("vodSeekBackHint")
    m.vodSeekForwardHint = m.top.FindNode("vodSeekForwardHint")
    m.vodPlayPauseHint = m.top.FindNode("vodPlayPauseHint")
    m.vodPlayIcon    = m.top.FindNode("vodPlayIcon")
    m.vodPauseIcon   = m.top.FindNode("vodPauseIcon")
    m.vodElapsedLbl  = m.top.FindNode("vodElapsedLbl")
    m.vodTotalLbl    = m.top.FindNode("vodTotalLbl")
    m.vodSeekBubble  = m.top.FindNode("vodSeekBubble")
    m.vodSeekLbl     = m.top.FindNode("vodSeekLbl")
    m.uiPaused       = false
    m.avInfo      = m.top.FindNode("avInfo")
    m.subGroup    = m.top.FindNode("subGroup")
    m.subLabel    = m.top.FindNode("subLabel")
    m.subShadow   = m.top.FindNode("subShadow")
    m.osd.ObserveField("visible", "OnVodOsdVisibilityChanged")
    m.vodSubs     = []
    m.subTracks   = []
    m.subCues     = []
    m.subCache    = CreateSubtitleCache()
    m.subLangIdx  = -1        ' -1 = apagado
    m.subCueIdx   = 0         ' cursor: última cue mostrada
    m.subOffset   = SubtitleOffsetPreference()
    m.nativeSubTrack = ""
    m.srtTask     = invalid
    m.slbTask    = invalid
    m.licTask    = invalid
    m.streamTask = invalid
    m.probeTask  = invalid
    m.proxyTask  = invalid
    m.slbData    = invalid
    m.liveAddr   = invalid
    m.streamHeaders = invalid
    m.lastDirectUrl = ""
    m.osdMode = "live"
    m.playGeneration = 0
    m.playStartedAt = 0
    m.previousVideoState = "none"
    m.liveGen = 0
    m.vodGen = 0
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    m.top.vodPlaybackState = m.vodPlaybackState
    m.acceptLiveVideoEvents = true
    m.liveSourceObservedLoad = false
    m.video.enableUI = false
    m.video.enableTrickPlay = false
    m.clockTimer = CreateObject("roSGNode", "Timer")
    m.clockTimer.duration = 15
    m.clockTimer.repeat   = true
    m.clockTimer.ObserveField("fire", "UpdateClock")
    m.clockTimer.control  = "start"
    m.playingVod   = false
    m.vodUrls      = invalid
    m.vodUrlIdx    = 0
    m.slbDataVod   = invalid
    m.vodLicense   = invalid
    m.vodMediaCode = ""
    m.vodVariants = []
    m.vodVariantIdx = 0
    m.vodProbeAttempt = 0
    m.vodFallbackTimer = invalid
    m.vodStartupRetainedPosition = invalid
    m.vodWatchTimer = invalid
    m.vodWatchdogEnabled = true
    m.vodIgnoreTerminal = false
    m.vodSourceInstalled = false
    m.vodRetryProgress = invalid
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.menuOpen = false
    m.menuMode = "vod"
    m.menuCursor = 0
    m.menuSubMode = ""
    m.menuSubCursor = 0
    m.menuRows = []
    m.menuSubItems = []
    m.menuAudioKey = ""
    m.menuAudioDirty = false
    m.menuSubtitleKey = ""
    m.menuSubtitleDirty = false
    m.audioMenuPlaybackSerial = 0
    m.screenModeIdx = ScreenModePreference()
    m.subSizeIdx    = SubtitleSizePreference()
    m.hardwareInfo = Hardware_Detect()
    ObserveVideoRenderer(m.video)
    m.top.ObserveField("channelCode",  "OnChannelCodeSet")
    m.top.ObserveField("channelLogo",  "OnChannelLogoChanged")
    m.top.ObserveField("vodPosterUrls","OnVodPosterUrlsChanged")
    if m.vodCoverPoster <> invalid
        m.vodCoverPoster.ObserveField("loadStatus", "OnVodCoverStatus")
    end if
    m.vodCoverUrls = []
    m.vodCoverIdx = 0
    m.top.ObserveField("vodContentId", "OnVodContentSet")
    m.top.ObserveField("vodUrl",       "OnVodUrlSet")
    m.top.ObserveField("control",      "OnControlChanged")
    m.top.ObserveField("poke",         "OnPoke")
    m.top.ObserveField("transport",    "OnTransport")
    m.top.ObserveField("displayMode",  "OnDisplayMode")
    m.vodNextEpisodeProjectionEnabled = m.top.ObserveField("episodeNavigation", "OnVodNearEndContextChanged")
    if not m.top.ObserveField("visible", "OnVodNearEndContextChanged") then m.vodNextEpisodeProjectionEnabled = false
    if not m.top.ObserveField("menuOpen", "OnVodNearEndContextChanged") then m.vodNextEpisodeProjectionEnabled = false
    m.liveOsdFavGroup = m.top.FindNode("liveOsdFavGroup")
    m.top.ObserveField("statusMessage", "OnStatusMessage")
    m.top.ObserveField("isFavorite", "OnFavoriteChanged")
    m.vodDuration = 0
    m.vodNativeDurationConfirmed = false
    m.slbCacheData = invalid
    m.slbCacheAt = 0
    m.liveChannelCode = ""
    m.liveColumnId = 76182
    m.liveLicAttempt = 0
    m.liveBackupUrls = []
    m.liveBackupHeaders = []
    m.bridgeTask = invalid
    m.bridgeStopTask = invalid
    m.bridgeSid = ""
    m.bridgeSessionHost = ""
    m.bridgeUsed = false
    m.playingBridge = false
    m.bestBridgeVariant = invalid
    m.tsProxyTask = invalid
    m.vodDurTask = invalid
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.tsActiveAudioIdx = 0
    m.vodDirectUrl = ""
    m.vodDirectHeaders = invalid
    ApplySubSize()
    ApplyScreenFormat()
    m.top.ObserveField("visible", "OnScreenModeVisible")
end sub

sub OnScreenModeVisible(event as Object)
    if event.GetData() <> true or m.top.visible <> true then return
    m.screenModeIdx = ScreenModePreference()
    ApplyScreenFormat()
end sub

sub OnFavoriteChanged(event as Object)
    isFav = (event.GetData() = true)
    if m.liveOsdFavGroup <> invalid
        m.liveOsdFavGroup.visible = isFav
        if m.liveOsdCategory <> invalid
            m.liveOsdCategory.translation = Tern(isFav, [464, 923], [306, 923])
            m.liveOsdCategory.width = Tern(isFav, 528, 686)
        end if
    end if
    if m.menuOpen then RenderPlayerMenu()
end sub
function OwnsVideoFormatEvent(event as Object, field as String) as Boolean
    if m.osdMode = "vod"
        if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return false
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return false
    end if
    if m.video = invalid or m.video.content = invalid then return false
    src = event.GetRoSGNode()
    if src = invalid then return false
    if not src.IsSameNode(m.video) then return false
    hasEpoch = (field = "audioFormat" and m.audioFormatHasNoticeEpoch = true) or (field = "videoFormat" and m.videoFormatHasNoticeEpoch = true)
    if hasEpoch
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return false
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return false
    end if
    return SafeStr(event.GetData()) = SafeStr(m.video[field])
end function
sub OnVideoFormat(event as Object)
    if not OwnsVideoFormatEvent(event, "videoFormat") then return
    raw = SafeStr(event.GetData())
    m.top.detectedVideoFormat = raw
    codec = Hardware_CodecLabel(raw)
    if codec <> "" and not m.bridgeUsed then m.top.detectedVideoCodec = codec
end sub
sub OnAudioFormat(event as Object)
    if not OwnsVideoFormatEvent(event, "audioFormat") then return
    m.top.detectedAudioFormat = SafeStr(event.GetData())
end sub
sub OnChannelLogoChanged(event as Object)
    u = SafeStr(event.GetData())
    if m.osdLogo <> invalid then m.osdLogo.uri = u
    if m.vodCoverPoster <> invalid and u <> ""
        if m.vodCoverUrls = invalid or m.vodCoverUrls.Count() = 0
            m.vodCoverPoster.uri = u
        end if
    end if
end sub
sub OnVodPosterUrlsChanged(event as Object)
    notifiedUrls = event.GetData()
    currentUrls = m.top.vodPosterUrls
    if notifiedUrls = invalid or currentUrls = invalid
        if notifiedUrls <> invalid or currentUrls <> invalid then return
    else
        if notifiedUrls.Count() <> currentUrls.Count() then return
        for i = 0 to currentUrls.Count() - 1
            if currentUrls[i] <> notifiedUrls[i] then return
        end for
    end if
    ApplyVodCoverUrls(currentUrls)
end sub
sub ApplyVodCoverUrls(urls as Dynamic)
    if m.vodCoverPoster = invalid then return
    if urls <> invalid and urls.Count() > 0
        m.vodCoverUrls = urls
        m.vodCoverIdx = 0
        print "[XuperCover] start count="; urls.Count()
        m.vodCoverPoster.uri = SafeStr(urls[0])
    else
        m.vodCoverUrls = []
        m.vodCoverIdx = 0
        print "[XuperCover] empty urls; using channel logo"
        m.vodCoverPoster.uri = SafeStr(m.top.channelLogo)
    end if
end sub
sub OnVodCoverStatus(event as Object)
    if m.vodCoverPoster = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.vodCoverPoster) then return
    st = SafeStr(event.GetData())
    if st <> "failed" or m.vodCoverPoster.loadStatus <> st then return
    if m.vodCoverUrls = invalid or m.vodCoverUrls.Count() = 0 then return
    nextIdx = m.vodCoverIdx + 1
    if nextIdx < m.vodCoverUrls.Count()
        m.vodCoverIdx = nextIdx
        u = SafeStr(m.vodCoverUrls[nextIdx])
        print "[XuperCover] fallback idx="; nextIdx
        m.vodCoverPoster.uri = u
    end if
end sub
sub OnVodContentSet(event as Object)
    contentId = event.GetData()
    if contentId = invalid or contentId = "" or contentId <> m.top.vodContentId then return
    if m.vodNextEpisodeProjectionEnabled = true then ClearVodNearEndNotice()
    m.vodWatchAttemptScope = CurrentWatchScope()
    m.vodPlaybackCatalogContext = CurrentPortalCatalogContext()
    m.vodManualSeek = invalid
    m.vodPostSeekSample = invalid
    m.vodPauseIntent = invalid
    m.vodDeferredSourceChoice = invalid
    m.vodCompletedEpisode = invalid
    if m.vodRetainedPause <> invalid then CancelVodRetainedPause()
    m.vodControlIndex = invalid
    if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
    retry = m.top.vodRetryRequest
    m.top.vodRetryRequest = {}
    retryPosition = 0
    if type(retry) = "roAssociativeArray"
        if retry.mode = "resume"
            retryPosition = ResolveExplicitVodResume(retry, contentId, SafeStr(m.top.vodSeriesContentId))
        else
            ' STOP revoca la generación fallida antes de que el usuario confirme el reintento.
            if retry.generation <> invalid and retry.generation + 1 = m.vodGen
                if retry.contentId = contentId and retry.seriesId = SafeStr(m.top.vodSeriesContentId)
                    if retry.position <> invalid and retry.position > 0 then retryPosition = Int(retry.position)
                end if
            end if
        end if
    end if
    m.vodRetryProgress = invalid
    RetireProxyForVod()
    ClosePlayerMenu()
    ResetSubContent()
    if m.subLabel <> invalid and m.subShadow <> invalid then LoadLocalSubtitlePresentationPreferences()
    m.vodGen = m.vodGen + 1
    m.top.menuActionGeneration = m.vodGen
    RetireVodSelection()
    m.vodVariants = []
    m.vodVariantIdx = 0
    SetVodPlaybackState("PLAYBACK_LOADING")
    ClearPlaybackError()
    m.acceptLiveVideoEvents = false
    m.liveSourceObservedLoad = false
    ' Revocar el origen anterior antes de STOP; Portal aún no instaló otro.
    m.osdMode = "vod"
    m.vodSourceInstalled = false
    m.vodIgnoreTerminal = true
    m.top.stateGeneration = m.liveGen
    m.top.state = "loading"
    if m.video <> invalid
        m.video.control = "stop"
        m.video.content = invalid
    end if
    m.pendingVodSeek = 0
    m.vodRetrySeek = invalid
    if retryPosition > 0 then m.vodRetrySeek = { generation:m.vodGen, position:retryPosition }
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.nativeSubTrack = ""
    m.top.detectedVideoCodec = ""
    m.liveOsd.visible = false
    SetPlaybackUiState("loading")
    m.osdTitle.text    = m.top.channelName
    catTxt = SafeStr(m.top.channelCategory).Trim()
    if catTxt = "" then catTxt = "VOD"
    m.osdCategory.text = UCase(catTxt)
    m.osdProgram.text  = catTxt
    m.osdChNumber.text = ""
    logoUri = SafeStr(m.top.channelLogo)
    m.osdLogo.uri      = logoUri
    ApplyVodCoverUrls(m.top.vodPosterUrls)
    m.vodDuration = 0
    m.liveBadge.visible = false
    m.liveBadgeLbl.visible = false
    m.directoBadge.visible = false
    m.directoLbl.visible = false
    m.progressFill.width = 0
    m.progressFill.visible = true
    if m.progressKnob <> invalid
        m.progressKnob.translation = [420, 819]
        m.progressKnob.visible = false
    end if
    if m.progressKnobHalo <> invalid
        m.progressKnobHalo.translation = [416, 815]
        m.progressKnobHalo.visible = false
    end if
    if m.vodElapsedLbl <> invalid then m.vodElapsedLbl.text = "0:00"
    if m.vodTotalLbl <> invalid then m.vodTotalLbl.text = "--:--"
    m.uiPaused = false
    backHint = m.top.FindNode("backHint")
    if backHint <> invalid then backHint.text = "↓ Opciones · ↑ Transporte · OK: elegir · Atrás: ocultar"
    m.vodUrls           = invalid
    m.vodUrlHeaders     = invalid
    m.slbDataVod        = invalid
    m.vodLicense        = invalid
    m.bridgeUsed        = false
    m.bridgeSid = ""
    m.bridgeSessionHost = ""
    m.playingBridge     = false
    m.bestBridgeVariant = invalid
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks     = invalid
    m.tsActiveAudioIdx  = 0
    m.vodDirectUrl      = ""
    m.vodDirectHeaders  = invalid

    columnId = m.top.columnId
    if columnId = invalid then columnId = 87026
    seriesContentId = SafeStr(m.top.vodSeriesContentId)   ' "" = película; <serie> = episodio
    op = "playVod"
    args = { contentId: contentId, columnId: columnId }
    if IsValidStr(seriesContentId)
        op = "playVodEp"
        args.seriesContentId = seriesContentId
    end if
    previousSlb = m.slbTask
    m.slbTask = invalid
    DetachVodPortalTask(previousSlb)
    cachedSlb = GetCachedSlb()
    if cachedSlb <> invalid
        m.slbDataVod = cachedSlb
    else
        slb = Api_OpTask("slbInfo", {})
        if slb = invalid
            FailVodPortalSelection()
            return
        end if
        slb.generation = m.vodGen
        m.slbTask = slb
        if not slb.ObserveField("rawResp", "OnVodSlbResp") or not slb.ObserveField("error", "OnVodStreamError")
            FailVodPortalSelection()
            return
        end if
    end if
    lic = Api_OpTask(op, args)
    if lic = invalid
        FailVodPortalSelection()
        return
    end if
    lic.generation = m.vodGen
    if m.licTask <> invalid then DetachVodPortalTask(m.licTask)
    m.licTask = lic
    if not lic.ObserveField("rawResp", "OnVodLicResp") or not lic.ObserveField("error", "OnVodStreamError")
        FailVodPortalSelection()
        return
    end if
    if m.vodWatchdogEnabled = true
        ArmVodWatchdog("portal")
        if m.vodWatchTimer = invalid
            FailVodPortalSelection()
            return
        end if
    end if
    ' No iniciar productores sin un receptor para el resultado y el error.
    if m.slbTask <> invalid then m.slbTask.control = "RUN"
    m.licTask.control = "RUN"
end sub
function GetCachedSlb() as Dynamic
    if m.slbCacheData = invalid then return invalid
    nowSec = CreateObject("roDateTime").AsSeconds()
    if nowSec - m.slbCacheAt > 300
        m.slbCacheData = invalid
        return invalid
    end if
    return m.slbCacheData
end function
sub SaveCachedSlb(data as Object)
    if data = invalid or data.cdn_list = invalid then return
    m.slbCacheData = data
    m.slbCacheAt = CreateObject("roDateTime").AsSeconds()
end sub
sub OnVodSlbResp(event as Object)
    if m.osdMode <> "vod" then return
    src = event.GetRoSGNode()
    if src = invalid or m.slbTask = invalid then return
    if not src.IsSameNode(m.slbTask) or src.generation <> m.vodGen then return
    m.slbTask = invalid
    DetachVodPortalTask(src)
    data = Api_ParseOp(event.GetData())
    if data = invalid or data.cdn_list = invalid
        m.slbCacheData = invalid
        FailVodPortalSelection()
        return
    end if
    SaveCachedSlb(data)
    m.slbDataVod = data
    TryStartVod()
end sub
sub OnVodLicResp(event as Object)
    if m.osdMode <> "vod" then return
    src = event.GetRoSGNode()
    if src = invalid or m.licTask = invalid then return
    if not src.IsSameNode(m.licTask) or src.generation <> m.vodGen then return
    m.licTask = invalid
    DetachVodPortalTask(src)
    lic = ExtractVodLicense(Api_ParseOp(event.GetData()))
    if lic = invalid
        FailVodPortalSelection()
        return
    end if
    ' La licencia no es aún una oferta de reproducción para el menú.
    m.vodLicense = lic
    TryStartVod()
end sub
sub DetachVodPortalTask(task as Object)
    if task = invalid then return
    task.UnobserveField("rawResp")
    task.UnobserveField("error")
    task.control = "STOP"
end sub
sub FailVodPortalSelection(timedOut = false as Boolean)
    if m.vodWatchTimer <> invalid
        if m.vodWatchTimer.watchKind = "portal" then RetireVodWatchdog()
    end if
    slbTask = m.slbTask
    licTask = m.licTask
    m.slbTask = invalid
    m.licTask = invalid
    DetachVodPortalTask(slbTask)
    DetachVodPortalTask(licTask)
    m.vodLicense = invalid
    m.playingVod = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    if timedOut
        m.top.lastErrorCode = -1006
        m.top.lastErrorMessage = "Tiempo de espera agotado"
        m.top.lastErrorDetail = "vod_timeout_portal"
        SetPlaybackUiState("timeout")
    else
        SetPlaybackUiState("error")
    end if
    m.top.state = "error"
end sub
function ExtractVodLicense(data as Object) as Dynamic
    if Type(data) <> "roAssociativeArray" then return invalid
    if Type(data.episodeList) <> "roArray" or data.episodeList.Count() = 0 then return invalid
    ep = data.episodeList[0]
    if Type(ep) <> "roAssociativeArray" then return invalid
    if Type(ep.totalMovieList) <> "roArray" or ep.totalMovieList.Count() = 0 then return invalid
    subs = []
    if Type(ep.subtitleList) = "roArray"
        for each s in ep.subtitleList
            if Type(s) = "roAssociativeArray" and Type(s.file) = "roArray" and s.file.Count() > 0 and Type(s.file[0]) = "roAssociativeArray"
                subUrl = SafeStr(s.file[0].url).Trim()
                if subUrl <> ""
                    subs.Push({ lang: SafeStr(s.language), url: subUrl })
                end if
            end if
        end for
    end if
    variants = []
    seen = {}
    duration = 0
    for each tm in ep.totalMovieList
        if Type(tm) = "roAssociativeArray" and Type(tm.movieList) = "roArray"
            for each mv in tm.movieList
                if Type(mv) = "roAssociativeArray"
                    mediaCode = SafeStr(mv.contentId)
                    license = ""
                    if Type(mv.licenseList) = "roArray" and mv.licenseList.Count() > 0 and Type(mv.licenseList[0]) = "roAssociativeArray"
                        license = SafeStr(mv.licenseList[0].license)
                    end if
                    if mediaCode <> "" and license <> "" and seen[mediaCode] = invalid
                        seen[mediaCode] = true
                        codec = Hardware_CodecFromMetadata(mv)
                    declaredEncoding = Hardware_CodecFromMetadata({encodeFormat:mv.encodeFormat})
                    declaredVideoCodec = Hardware_CodecFromMetadata({videoCodec:mv.videoCodec})
                    ' Dos campos contradictorios no acreditan ningún códec de esta variante.
                    if declaredEncoding <> "" and declaredVideoCodec <> "" and declaredEncoding <> declaredVideoCodec then codec = ""
                        ' La capacidad se decide con evidencia de esta variante.
                        itemDuration = VodDurationOf(mv, ep)
                        if duration = 0 and itemDuration > 0 then duration = itemDuration
                        rawEnc = LCase(SafeStr(mv.encodeFormat))
                        vfmt = LCase(SafeStr(mv.videoFormat))
                        audioInfo = VodFirstStr(mv, tm, ep, ["audioInfo", "audio", "language", "lang"])
                        qText = VodFirstStr(mv, tm, ep, ["quality", "resolution", "videoResolution", "definition", "clarity", "clarityName", "videoDefinition"])
                        variants.Push({
                            mediaCode: mediaCode,
                            license: license,
                            codec: codec,
                            rawEncode: rawEnc,
                            videoFormat: vfmt,
                            audioInfo: audioInfo,
                            quality: qText,
                            height: VodTrackHeight(mv, tm, qText),
                            bitrateKbps: VodTrackBitrate(mv),
                            frameRate: VodTrackNumber(mv, ["frameRate", "fps", "videoFps"]),
                            duration: itemDuration
                        })
                    end if
                end if
            end for
        end if
    end for
    if variants.Count() = 0 then return invalid
    return { variants: variants, subs: subs, duration: duration }
end function
function VodFirstStr(mv as Object, tm as Object, ep as Object, keys as Object) as String
    for each src in [mv, tm, ep]
        if src <> invalid
            for each k in keys
                v = SafeStr(src[k]).Trim()
                if v <> "" then return v
            end for
        end if
    end for
    return ""
end function
function VodTrackNumber(src as Object, keys as Object) as Float
    if src = invalid or GetInterface(src, "ifAssociativeArray") = invalid then return 0.0
    numberRx = CreateObject("roRegex", "^[0-9]{1,8}(?:\.[0-9]{1,12})?$", "")
    for each k in keys
        raw = src[k]
        rawType = LCase(Type(raw))
        if rawType = "string" or rawType = "rostring" or rawType = "integer" or rawType = "roint" or rawType = "rointeger" or rawType = "longinteger" or rawType = "rolonginteger" or rawType = "float" or rawType = "rofloat" or rawType = "double" or rawType = "rodouble"
            value = SafeStr(raw).Trim()
            ' Val puede aceptar un prefijo numérico de una cadena inválida.
            if numberRx.IsMatch(value)
                n = Val(value)
                if n > 0 then return n + 0.0
            end if
        end if
    end for
    return 0.0
end function
function VodTrackBitrate(mv as Object) as Float
    if mv = invalid then return 0.0
    for each k in ["videoBitrate", "videoBitRate", "bitrate", "bitRate", "rate"]
        s = SafeStr(mv[k]).Trim()
        if s <> ""
            n = Val(s)
            if n > 0
                l = LCase(s)
                if Instr(1, l, "mbps") > 0 or Right(l, 1) = "m" then return n * 1000.0
                if n > 10000 then return n / 1000.0
                return n
            end if
        end if
    end for
    return 0.0
end function
function VodTrackHeight(mv as Object, tm as Object, qText as String) as Integer
    for each source in [mv, tm]
        for each key in ["videoHeight", "height", "pixelHeight"]
            declared = VodTrackNumber(source, [key])
            ' La altura es un número entero de píxeles, no una fracción.
            if declared > 0 and declared <= 16384
                if declared = Int(declared) then return Int(declared)
            end if
        end for
    end for
    qualityText = LCase(qText.Trim())
    ' Sólo las declaraciones de calidad completas son una pista de altura.
    ' No inferir UHD a partir de texto libre, negaciones o errores.
    suffixRx = CreateObject("roRegex", "[ \t]+(?:hdr|sdr)$", "")
    qualityText = suffixRx.Replace(qualityText, "")
    aliases = {"4k":2160, uhd:2160, "4k uhd":2160, fhd:1080, "full hd":1080, hd:720, sd:480}
    if aliases.DoesExist(qualityText) then return aliases[qualityText]
    qualityRx = CreateObject("roRegex", "^(?:[1-9][0-9]{2,4}[x×*])?(360|480|720|1080|1440|2160)(?:p(?:24|25|30|50|60)?)?$", "")
    matched = qualityRx.Match(qualityText)
    if matched.Count() = 2 then return Int(Val(matched[1]))
    return 0
end function
function VodDurationOf(mv as Object, ep as Object) as Integer
    for each src in [mv, ep]
        if src <> invalid
            for each k in ["duration", "timeLen", "totalTime", "time", "playTime", "length"]
                v = src[k]
                if v <> invalid
                    s = SafeStr(v).Trim()
                    if s <> ""
                        if Instr(1, s, ":") > 0
                            parts = s.Split(":")
                            if parts.Count() = 3
                                secs = Int(Val(parts[0])) * 3600 + Int(Val(parts[1])) * 60 + Int(Val(parts[2]))
                                if secs > 0 then return secs
                            else if parts.Count() = 2
                                secs = Int(Val(parts[0])) * 60 + Int(Val(parts[1]))
                                if secs > 0 then return secs
                            end if
                        end if
                        n = Val(s)
                        if n > 100000 then n = n / 1000
                        ni = Int(n)
                        if ni > 0 then return ni
                    end if
                end if
            end for
        end if
    end for
    return 0
end function
function VodCollectCdns(slbData as Object) as Object
    out = []
    seen = {}
    if slbData = invalid or slbData.cdn_list = invalid then return out
    for pass = 0 to 2
        for each entry in slbData.cdn_list
            if entry <> invalid and SafeStr(entry.tag) = "vod" and entry.url_list <> invalid and entry.url_list.Count() > 0
                authUrl = ""
                for each ul in entry.url_list
                    u = SafeStr(ul.url).Trim()
                    if u <> ""
                        isFree = (LCase(SafeStr(ul.tag)) = "free" or Instr(1, u, "tag=free") > 0)
                        isCfl  = (LCase(SafeStr(ul.sign_type)) = "cfl" or Instr(1, u, "sign_type=cfl") > 0)
                        if pass = 0 and isFree and isCfl
                            authUrl = u : exit for
                        else if pass = 1 and isFree
                            authUrl = u : exit for
                        else if pass = 2 and authUrl = ""
                            authUrl = u
                        end if
                    end if
                end for
                if authUrl <> ""
                    for each rawAddr in [SafeStr(entry.main_addr), SafeStr(entry.spared_addr)]
                        h = HostOf(rawAddr)
                        if h <> "" and seen[h] = invalid
                            seen[h] = true
                            out.Push({ host: h, auth: authUrl })
                        end if
                    end for
                end if
            end if
        end for
        if out.Count() > 0 and pass < 2 then exit for
    end for
    return out
end function
function VodVariantAudioTokens() as Object
    out = []
    if m.osdMode <> "vod" or m.vodVariants = invalid then return out
    if m.vodVariantIdx = invalid or m.vodVariantIdx < 0 or m.vodVariantIdx >= m.vodVariants.Count() then return out
    a = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo).Trim()
    if a = "" then return out
    for each tk in SplitVodAudioMetadata(a)
        trimmed = tk.Trim()
        if trimmed <> "" then out.Push(trimmed)
    end for
    return out
end function
function VodVariantScore(v as Object, hw as Object, containerPenalty as Integer) as Integer
    score = containerPenalty
    codecName = SafeStr(v.codec)
    supported = Hardware_VariantSupported(hw, codecName, v.height)
    if supported = false
        score = score + 20000
    else if codecName = "H.265/HEVC" and supported = true
        score = score + 80
    else if codecName <> "H.264/AVC"
        score = score + 160
    end if
    if codecName = "AV1" or codecName = "VP9"
        score = score + 500
    end if
    score = score + VodAudioPenalty(SafeStr(v.audioInfo))
    h = 0
    if v.height <> invalid then h = v.height
    ' El perfil UHD probado sólo orienta la preferencia del mismo códec.
    preferUhd = false
    if hw <> invalid and codecName = "H.265/HEVC" and supported = true
        preferUhd = (hw.hevcMain4k = true)
    end if
    if preferUhd
        if h >= 2000 then score = score + 0 else if h >= 1000 then score = score + 120 else if h >= 700 then score = score + 240 else if h > 0 then score = score + 360
    else
        if h >= 1000 and h < 2000
            score = score + 0
        else if h >= 700 and h < 1000
            score = score + 150
        else if h > 0 and h < 700
            score = score + 300
        else if h >= 2000
            score = score + 800
        end if
    end if
    if v.frameRate <> invalid and v.frameRate > 30 then score = score + 300
    if v.bitrateKbps <> invalid and v.bitrateKbps > 9000 then score = score + 250
    return score
end function
sub TryStartVod()
    if m.slbDataVod = invalid or m.vodLicense = invalid then return
    if m.vodWatchTimer <> invalid
        if m.vodWatchTimer.watchKind = "portal" then RetireVodWatchdog()
    end if
    license = m.vodLicense
    m.vodLicense = invalid
    k = v4a21()
    if k = invalid
        FailVodPortalSelection()
        return
    end if
    cdns = VodCollectCdns(m.slbDataVod)
    if cdns.Count() = 0
        m.slbCacheData = invalid
        FailVodPortalSelection()
        return
    end if
    playable = []
    bridgeHost = ReadVideoBridgeHost()
    rejectedNativeVariant = false
    rejectedUhdVariant = false
    eligibleVariant = false
    for each variant in license.variants
        supported = Hardware_VariantSupported(m.hardwareInfo, SafeStr(variant.codec), variant.height)
        if bridgeHost = "" and supported = false
            rejectedNativeVariant = true
            if variant.height <> invalid and variant.height >= 2160 then rejectedUhdVariant = true
        else
            eligibleVariant = true
            baseTpl = SafeStr(k.vodUrl)
            routeSpecs = [{ template: baseTpl, pen: 150 }]
            if LCase(SafeStr(variant.videoFormat).Trim()) = "mp4"
                pathEnd = Len(baseTpl) + 1
                queryAt = Instr(1, baseTpl, "?")
                fragmentAt = Instr(1, baseTpl, "#")
                if queryAt > 0 and queryAt < pathEnd then pathEnd = queryAt
                if fragmentAt > 0 and fragmentAt < pathEnd then pathEnd = fragmentAt
                path = Left(baseTpl, pathEnd - 1)
                if Right(path, 9) = "_media.ts"
                    mp4Tpl = Left(path, Len(path) - 2) + "mp4" + Mid(baseTpl, pathEnd)
                    routeSpecs = [{ template: mp4Tpl, pen: 0 }, { template: baseTpl, pen: 500 }]
                end if
            end if
            for each spec in routeSpecs
                urls = []
                urlHeaders = []
                format = ""
                templates = [spec.template]
                ' El sufijo de autorización no forma parte del esquema.
                if Left(LCase(spec.template), 7) = "http://" then templates.Push("https://" + Mid(spec.template, 8))
                for each template in templates
                    for each cdn in cdns
                        url = v4a28(template, { host: cdn.host, code: variant.mediaCode })
                        if url <> ""
                            if format = "" then format = StreamFormatForUrl(url)
                            urls.Push(url)
                            urlHeaders.Push(StreamHeaders(k, cdn.auth, variant.license))
                        end if
                    end for
                end for
                if format <> "" and urls.Count() > 0
                    score = VodVariantScore(variant, m.hardwareInfo, spec.pen)
                    entry = {
                        mediaCode: variant.mediaCode,
                        codec: variant.codec,
                        duration: variant.duration,
                        audioInfo: variant.audioInfo,
                        quality: variant.quality,
                        height: variant.height,
                        rawEncode: variant.rawEncode,
                        urls: urls,
                        urlHeaders: urlHeaders,
                        headers: urlHeaders[0],
                        format: format,
                        score: score
                    }
                    playable.Push(entry)
                end if
            end for
        end if
    end for
    if playable.Count() = 0 and rejectedNativeVariant and not eligibleVariant
        m.vodVariants = []
        m.bestBridgeVariant = invalid
        m.playingVod = false
        m.top.lastErrorDetail = "vod_no_compatible_variant"
        if rejectedUhdVariant then m.top.lastErrorDetail = "vod_4k_not_supported"
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
    if playable.Count() = 0
        print "[XuperVOD] No playable variants found"
        FailVodPortalSelection()
        return
    end if
    ' La capacidad nativa precede a la preferencia de calidad y al score.
    qualityPreference = VodQualityPreference()
    n = playable.Count()
    for i = 0 to n - 2
        for j = i + 1 to n - 1
            leftSupport = Hardware_VariantSupported(m.hardwareInfo, SafeStr(playable[i].codec), playable[i].height)
            rightSupport = Hardware_VariantSupported(m.hardwareInfo, SafeStr(playable[j].codec), playable[j].height)
            nativePriority = (rightSupport = true and leftSupport <> true)
            unknownPriority = (rightSupport = invalid and leftSupport = false)
            leftRank = VodQualityPreferenceRank(qualityPreference, playable[i].height)
            rightRank = VodQualityPreferenceRank(qualityPreference, playable[j].height)
            preferredQuality = rightRank < leftRank
            preferredScore = rightRank = leftRank and playable[j].score < playable[i].score
            if nativePriority or unknownPriority or (leftSupport = rightSupport and (preferredQuality or preferredScore))
                tmp = playable[i]
                playable[i] = playable[j]
                playable[j] = tmp
            end if
        end for
    end for
    m.vodVariants = playable
    m.vodSubs = license.subs
    m.vodDuration = license.duration
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.bestBridgeVariant = playable[0]
    bestSupported = Hardware_VariantSupported(m.hardwareInfo, SafeStr(playable[0].codec), playable[0].height)
    if bestSupported = false and bridgeHost <> ""
        print "[XuperBridge] Sin variante nativa compatible; usando integración opcional"
        TryStartVodViaBridge(playable[0])
        return
    end if
    PlayVodUrl()
end sub
sub RetireVodSelection()
    m.vodNativeDurationConfirmed = false
    if m.vodNextEpisodeProjectionEnabled = true then ClearVodNearEndNotice()
    m.vodDeferredSourceChoice = invalid
    if m.vodSeekBubble <> invalid then ClearVodSeekIntent()
    m.vodObservedRouteFormat = invalid
    retiringProbe = m.probeTask
    m.probeTask = invalid
    m.vodProbeAlternateIndex = invalid
    if m.vodAltProbeDeadline <> invalid then RetireVodAlternateProbeDeadline()
    m.vodRetrySeek = invalid
    m.vodRetryProgress = invalid
    RetireVodWatchdog()
    StopVodDurTask()
    StopTsProxy()
    m.tsSelectable = false
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.vodDirectUrl = ""
    m.vodDirectHeaders = invalid
    RetireVodFallbackTimer()
    if retiringProbe <> invalid then retiringProbe.control = "STOP"
    if m.bridgeTask <> invalid then m.bridgeTask.control = "STOP"
    m.bridgeTask = invalid
    if SafeStr(m.bridgeSid) <> "" then StopPcBridge()
    m.playingBridge = false
    m.bridgeUsed = false
end sub
sub TryStartVodViaBridge(variant as Object)
    retry = m.vodRetrySeek
    RetireVodSelection()
    m.vodRetrySeek = invalid
    host = ReadVideoBridgeHost()
    t = invalid
    if host <> "" and variant <> invalid then t = CreateVideoBridgeTask()
    if t <> invalid
        if not t.ObserveField("result", "OnBridgeSessionResult") then t = invalid
    end if
    if t = invalid
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.bridgeUsed = true
    m.bridgeSid = ""
    m.bridgeSessionHost = host
    m.playingVod = false
    m.playingBridge = false
    SetPlaybackUiState("loading")
    SetVodPlaybackState("PLAYBACK_LOADING")
    FlashAV("Preparando una ruta alternativa…")
    seekStart = 0
    if m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
        seekStart = m.pendingVodSeek
        m.pendingVodSeek = 0
    else if retry <> invalid and retry.generation = m.vodGen and retry.attempt = invalid
        seekStart = retry.position
    end if
    t.generation = m.vodGen
    t.action = "session"
    t.bridgeHost = host
    t.payload = {
        urls: variant.urls,
        headerList: variant.urlHeaders,
        headers: variant.headers,
        title: SafeStr(m.top.channelName),
        audioInfo: SafeStr(variant.audioInfo),
        startSec: seekStart
    }
    m.bridgeTask = t
    t.control = "RUN"
end sub
sub OnBridgeSessionResult(event as Object)
    if m.bridgeTask = invalid or not m.bridgeTask.IsSameNode(event.GetRoSGNode()) then return
    res = event.GetData()
    if res = invalid or res.generation <> m.vodGen then return
    ' Una respuesta terminal consume la solicitud, no la sesión remota.
    session_owner = m.bridgeTask
    m.bridgeTask = invalid
    session_owner.UnobserveField("result")
    if res.ok = true and SafeStr(res.playUrl) <> ""
        m.bridgeSid = SafeStr(res.sid)
        m.bridgeSessionHost = session_owner.bridgeHost
        SetPlaybackUiState("none")
        m.playingBridge = true
        enc = SafeStr(res.encoder)
        if enc = "" then enc = "H.264"
        FlashAV("Ruta alternativa activa (" + enc + ")")
        print "[XuperBridge] Playing HLS enc="; enc
        PlayUrl(SafeStr(res.playUrl), invalid, false, "hls")
        return
    end if
    print "[XuperBridge] Error: "; SafeStr(res.error)
    SetPlaybackUiState("none")
    m.playingBridge = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    m.top.lastErrorCode = -1005
    m.top.lastErrorMessage = "No se pudo iniciar la reproducción por una ruta alternativa."
    SetPlaybackUiState("nocodec")
    m.top.state = "nocodec"
end sub
sub StopPcBridge()
    host = SafeStr(m.bridgeSessionHost)
    sid = SafeStr(m.bridgeSid)
    m.bridgeTask = invalid
    m.bridgeSessionHost = ""
    m.bridgeSid = ""
    ' La preferencia actual no identifica al dueño de una sesión anterior.
    if host = "" or sid = "" then return
    t = CreateVideoBridgeTask()
    if t = invalid then return
    t.action = "stop"
    t.bridgeHost = host
    t.payload = { sid: sid }
    m.bridgeStopTask = t
    t.control = "RUN"
end sub
function StreamFormatForUrl(url as String, fallback = "hls" as String) as String
    path = LCase(url)
    fragmentPos = Instr(1, path, "#")
    if fragmentPos > 0 then path = Left(path, fragmentPos - 1)
    queryPos = Instr(1, path, "?")
    if queryPos > 0 then path = Left(path, queryPos - 1)
    authorityStart = 0
    schemePos = Instr(1, path, "://")
    if schemePos > 1 and Instr(1, path, "/") = schemePos + 1 then authorityStart = schemePos + 3
    if Left(path, 2) = "//" then authorityStart = 3
    if authorityStart > 0
        pathStart = Instr(authorityStart, path, "/")
        if pathStart = 0 then return fallback
        path = Mid(path, pathStart)
    end if
    if Right(path, 5) = ".m3u8" then return "hls"
    if Right(path, 4) = ".mpd" then return "dash"
    if Right(path, 4) = ".mp4" or Right(path, 4) = ".m4v" or Right(path, 4) = ".mov" then return "mp4"
    if Right(path, 4) = ".mkv" then return "mkv"
    if Right(path, 3) = ".ts" then return "ts"
    if Right(path, 4) = ".ism" then return "smooth"
    return fallback
end function
sub LaunchVodStream(url as String, headers as Dynamic, fmt as String)
    m.vodNativeDurationConfirmed = false
    StopVodDurTask()
    m.tsSelectable = (fmt = "ts" and Left(LCase(url), 7) = "http://")
    m.tsActiveAudioIdx = 0
    m.vodDirectUrl = url
    m.vodDirectHeaders = headers
    m.tsAudioTracks = invalid
    useProxy = false
    if m.tsSelectable
        tokens = VodVariantAudioTokens()
        if tokens.Count() > 1
            if m.vodTargetAudioIdx >= 0
                useProxy = true
            else if AudioLanguagePreference() = "automatic"
                audStr = ""
                if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
                    audStr = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo)
                end if
                if AudioTokenPenalty(tokens[0]) > 200 and VodAudioPenalty(audStr) <= 200
                    useProxy = true
                end if
            end if
        end if
    end if
    if useProxy
        audStr = ""
        if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            audStr = SafeStr(m.vodVariants[m.vodVariantIdx].audioInfo)
        end if
        StartTsAudioProxy(url, headers, audStr, m.vodTargetAudioIdx)
    else
        StopTsProxy()
        PlayUrl(url, headers, false, fmt)
    end if
    if fmt = "ts" and (m.vodDuration = invalid or m.vodDuration <= 60)
        StartVodDurTask(url, headers)
    end if
end sub
function SingleLangName(code as String) as String
    c = LCase(code).Trim()
    if Instr(1, c, "latino") > 0 or Instr(1, c, "latam") > 0 or c = "419" then return "Español Latino"
    if Instr(1, c, "castellano") > 0 then return "Español (Cast.)"
    if c = "es" or c = "spa" or c = "esp" or Instr(1, c, "espa") > 0 or Instr(1, c, "spanish") > 0 then return "Español"
    if c = "en" or c = "eng" or Instr(1, c, "english") > 0 then return "Inglés"
    if c = "pt" or c = "por" or Instr(1, c, "portug") > 0 or Instr(1, c, "brasil") > 0 then return "Portugués"
    if c = "fr" or c = "fra" or c = "fre" then return "Francés"
    if c = "ja" or c = "jpn" then return "Japonés"
    if c = "" then return "Idioma"
    return UCase(c)
end function
function LangName(code as String) as String
    s = SafeStr(code).Trim()
    if s = "" then return "Idioma"
    if Instr(1, s, ",") = 0 then return SingleLangName(s)
    parts = s.Split(",")
    out = ""
    seen = {}
    for each p in parts
        lbl = SingleLangName(p)
        if lbl <> "" and seen[lbl] = invalid
            seen[lbl] = true
            if out <> "" then out = out + " · "
            out = out + lbl
        end if
    end for
    if out = "" then return UCase(s)
    return out
end function
sub OnChannelCodeSet(event as Object)
    channelCode = event.GetData()
    if channelCode = invalid or channelCode = "" or channelCode <> m.top.channelCode then return
    if m.vodNextEpisodeProjectionEnabled = true then ClearVodNearEndNotice()
    m.vodPauseIntent = invalid
    m.vodDeferredSourceChoice = invalid
    m.vodWatchAttemptScope = invalid
    m.vodPlaybackCatalogContext = invalid
    if m.vodRetainedPause <> invalid then CancelVodRetainedPause()
    ClosePlayerMenu()
    ResetSubContent()
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.nativeSubTrack = ""
    m.liveGen = m.top.requestGeneration
    m.vodGen = m.vodGen + 1
    m.top.menuActionGeneration = m.vodGen
    m.acceptLiveVideoEvents = false
    m.liveSourceObservedLoad = false
    RetireVodSelection()
    m.video.control = "stop"
    m.video.content = invalid
    m.playGeneration = m.playGeneration + 1
    m.playStartedAt = CreateObject("roDateTime").AsSeconds()
    m.osdMode = "live"
    m.top.detectedVideoCodec = ""
    m.osd.visible = false
    SetPlaybackUiState("loading")
    backHint = m.top.FindNode("backHint")
    if backHint <> invalid then backHint.text = "OK Menú   ·   Atrás salir"
    m.liveOsdTitle.text = m.top.channelName
    m.liveOsdCategory.text = SafeStr(m.top.channelCategory)
    m.liveOsdLogo.uri = SafeStr(m.top.channelLogo)
    m.osdTitle.text    = m.top.channelName
    m.osdCategory.text = SafeStr(m.top.channelCategory)
    m.osdChNumber.text = "Canal " + SafeStr(m.top.channelNumber)
    m.osdLogo.uri       = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = true
    m.liveBadgeLbl.visible = true
    m.directoBadge.visible = true
    m.directoLbl.visible = true
    m.progressFill.visible = true
    m.slbData  = invalid
    m.liveAddr = invalid
    m.liveChannelCode = channelCode
    columnId = m.top.columnId
    if columnId = invalid then columnId = 76182
    m.liveColumnId = columnId
    m.liveLicAttempt = 0
    cachedSlb = GetCachedSlb()
    if cachedSlb <> invalid
        m.slbData = cachedSlb
    else
        slb = Api_OpTask("slbInfo", {})
        if slb = invalid
            m.top.stateGeneration = m.liveGen
            SetPlaybackUiState("error")
            m.top.state = "error"
            return
        end if
        slb.generation = m.liveGen
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        m.slbTask = slb
        m.slbTask.ObserveField("rawResp", "OnSlbResp")
        m.slbTask.ObserveField("error",   "OnStreamError")
        m.slbTask.control = "RUN"
    end if
    lic = Api_OpTask("startPlayLive", { channelCode: channelCode, columnId: columnId })
    if lic = invalid
        m.top.stateGeneration = m.liveGen
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    lic.generation = m.liveGen
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnLicResp")
    m.licTask.ObserveField("error",   "OnStreamError")
    m.licTask.control = "RUN"
end sub
function RetryLiveLicenseFallback() as Boolean
    if m.liveLicAttempt >= 1 or SafeStr(m.liveChannelCode) = "" then return false
    if m.liveColumnId = 0 then return false
    m.liveLicAttempt = m.liveLicAttempt + 1
    lic = Api_OpTask("startPlayLive", { channelCode: m.liveChannelCode, columnId: 0 })
    if lic = invalid then return false
    lic.generation = m.liveGen
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnLicResp")
    m.licTask.ObserveField("error",   "OnStreamError")
    m.licTask.control = "RUN"
    return true
end function
function IsFormatError() as Boolean
    if m.video.HasField("errorInfo")
        info = m.video.GetField("errorInfo")
        if Type(info) = "roAssociativeArray"
            category = LCase(SafeStr(info.category).Trim())
            if category = "http" or category = "drm" then return false
        end if
    end if
    msg = LCase(SafeStr(m.video.errorMsg))
    ' Una falla de red o licencia no acredita incompatibilidad del contenido.
    for each phrase in ["unsupported format", "unsupported stream format", "unsupported media format",
        "unsupported audio", "unsupported video", "unsupported codec", "unknown media format",
        "format is not supported", "format not supported", "codec is not supported", "codec not supported"]
        if Instr(1, msg, phrase) > 0 then return true
    end for
    return false
end function
sub OnStreamError(event as Object)
    if m.osdMode <> "live" then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    ownsLicense = m.licTask <> invalid and src.isSameNode(m.licTask)
    ownsSlb = m.slbTask <> invalid and src.isSameNode(m.slbTask)
    if not ownsLicense and not ownsSlb then return
    if ownsLicense and RetryLiveLicenseFallback() then return
    SetPlaybackUiState("none")
    m.top.stateGeneration = m.liveGen
    SetPlaybackUiState("error")
    m.top.state = "error"
end sub
sub OnVodStreamError(event as Object)
    if m.osdMode <> "vod" then return
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    ownsLicense = m.licTask <> invalid and src.IsSameNode(m.licTask)
    ownsSlb = m.slbTask <> invalid and src.IsSameNode(m.slbTask)
    if not ownsLicense and not ownsSlb then return
    FailVodPortalSelection()
end sub
sub OnSlbResp(event as Object)
    if m.osdMode <> "live" then return
    src = event.GetRoSGNode()
    if src = invalid or m.slbTask = invalid then return
    if not src.IsSameNode(m.slbTask) then return
    if src.generation <> m.liveGen then return
    data = Api_ParseOp(event.GetData())
    if data = invalid or data.cdn_list = invalid
        m.slbCacheData = invalid
        m.top.stateGeneration = m.liveGen
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    SaveCachedSlb(data)
    m.slbData = data
    TryStartPlayback()
end sub
sub OnLicResp(event as Object)
    if m.osdMode <> "live" then return
    src = event.GetRoSGNode()
    if src = invalid or m.licTask = invalid then return
    if not src.IsSameNode(m.licTask) then return
    if src.generation <> m.liveGen then return
    data = Api_ParseOp(event.GetData())
    chosen = invalid
    if Type(data) = "roAssociativeArray" and Type(data.liveAddressList) = "roArray"
        for each route in data.liveAddressList
            if Type(route) = "roAssociativeArray"
                if IsValidStr(route.playCode) and IsValidStr(route.license)
                    if route.playCode.Trim() <> "" and route.license.Trim() <> ""
                        chosen = route
                        exit for
                    end if
                end if
            end if
        end for
    end if
    if chosen = invalid
        if RetryLiveLicenseFallback() then return
        m.top.stateGeneration = m.liveGen
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    m.liveAddr = chosen
    TryStartPlayback()
end sub
sub TryStartPlayback()
    if m.slbData = invalid or m.liveAddr = invalid then return
    slbData = m.slbData
    liveAddr = m.liveAddr
    slbTask = m.slbTask
    licTask = m.licTask
    ' La entrega consume el par y revoca ambos productores antes del relevo.
    m.slbData = invalid
    m.liveAddr = invalid
    m.slbTask = invalid
    m.licTask = invalid
    for each task in [slbTask, licTask]
        if task <> invalid
            task.UnobserveField("rawResp")
            task.UnobserveField("error")
            task.control = "STOP"
        end if
    end for
    reqs = BuildStreamRequests(slbData, liveAddr)
    SetPlaybackUiState("none")
    if reqs = invalid or reqs.Count() = 0
        m.slbCacheData = invalid
        m.top.stateGeneration = m.liveGen
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    fbUrls = []
    fbHeaders = []
    for i = 1 to reqs.Count() - 1
        fbUrls.Push(reqs[i].url)
        fbHeaders.Push(reqs[i].headers)
    end for
    m.liveBackupUrls = fbUrls
    m.liveBackupHeaders = fbHeaders
    StartLive(reqs[0].url, reqs[0].headers, fbUrls, fbHeaders)
end sub
function BuildStreamRequests(slbData as Object, liveAddr as Object) as Object
    out = []
    k = v4a21()
    if k = invalid or slbData.cdn_list = invalid or liveAddr = invalid then return out
    mediaCode = SafeStr(liveAddr.playCode)
    license = SafeStr(liveAddr.license)
    if mediaCode = "" or license = "" then return out
    seen = {}

    ' 1) Prioridad: cdn_type = "4" (comportamiento nativo Roku + spared_addr)
    for each entry in slbData.cdn_list
        if entry <> invalid and SafeStr(entry.tag) = "live" and SafeStr(entry.cdn_type) = "4" and entry.url_list <> invalid and entry.url_list.Count() > 0
            authUrl = SafeStr(entry.url_list[0].url).Trim()
            if authUrl <> ""
                for each rawAddr in [SafeStr(entry.main_addr), SafeStr(entry.spared_addr)]
                    h = HostOf(rawAddr)
                    if h <> "" and seen[h] = invalid
                        seen[h] = true
                        hdrs = StreamHeaders(k, authUrl, license)
                        hdrs["X-Buffer"] = "0"
                        out.Push({
                            url: v4a28(k.liveUrl, { host: h, code: mediaCode }),
                            headers: hdrs
                        })
                    end if
                end for
            end if
        end if
    end for

    ' 2) Respaldo: entradas tag="live" con sign_type=cfl / token= y firma sign_o3
    for pass = 0 to 1
        for each entry in slbData.cdn_list
            if entry <> invalid and SafeStr(entry.tag) = "live" and entry.url_list <> invalid
                for each ul in entry.url_list
                    authBase = SafeStr(ul.url).Trim()
                    if authBase <> ""
                        isCfl = (LCase(SafeStr(ul.sign_type)) = "cfl" or Instr(1, authBase, "sign_type=cfl") > 0)
                        hasTok = (Instr(1, authBase, "token=") > 0)
                        if (pass = 0 and isCfl) or (pass = 1 and hasTok)
                            signedAuth = SignLiveAuthO3(authBase)
                            for each rawAddr in [SafeStr(entry.main_addr), SafeStr(entry.spared_addr)]
                                h = HostOf(rawAddr)
                                if h <> "" and seen[h] = invalid
                                    seen[h] = true
                                    hdrs = StreamHeaders(k, signedAuth, license)
                                    hdrs["X-Buffer"] = "0"
                                    out.Push({
                                        url: v4a28(k.liveUrl, { host: h, code: mediaCode }),
                                        headers: hdrs
                                    })
                                end if
                            end for
                        end if
                    end if
                end for
            end if
        end for
    end for
    return out
end function
function SignLiveAuthO3(authBase as String) as String
    if authBase = "" or Instr(1, authBase, "sign2=") > 0 then return authBase
    rx = CreateObject("roRegex", "token=([0-9a-fA-F]{32})", "")
    mm = rx.Match(authBase)
    if mm.Count() < 2 then return authBase
    tok = mm[1]
    dt = CreateObject("roDateTime")
    tsMs = dt.AsSeconds().ToStr() + Right("00" + dt.GetMilliseconds().ToStr(), 3)
    sig = LiveSignO3(tok, tsMs)
    if sig = "" then return authBase
    return authBase + "&sign2_method=sign_o3&instance=0&start_moment=" + tsMs + "&sign2=" + sig
end function
function LivePairAdd(a as Object, b as Object) as Object
    lo = a[0] + b[0]
    hi = a[1] + b[1] + Int(lo / 65536)
    return [lo and &hFFFF, hi and &hFFFF]
end function
function LiveRotl(a as Object, s as Integer, pow2 as Object) as Object
    lo = a[0]
    hi = a[1]
    if s >= 16
        t = lo : lo = hi : hi = t
        s = s - 16
    end if
    if s = 0 then return [lo, hi]
    p1 = pow2[s]
    p2 = pow2[16 - s]
    nlo = ((lo * p1) or Int(hi / p2)) and &hFFFF
    nhi = ((hi * p1) or Int(lo / p2)) and &hFFFF
    return [nlo, nhi]
end function
function LiveBitXor(a as Integer, b as Integer) as Integer
    return ((a or b) and (not (a and b))) and &hFFFF
end function
function LiveSignO3(token as String, tsMs as String) as String
    ba = CreateObject("roByteArray")
    ba.FromAsciiString("token=" + token + "&sign2_method=sign_o3&instance=0&start_moment=" + tsMs)
    salt = [115,97,108,116,51,51,51,51,61,52,152,13,10,21,50,201,195,130,23,8,192]
    for each b in salt
        ba.Push(b)
    end for
    t = ba.Count()
    padZero = (56 - ((t + 1) mod 64) + 64) mod 64
    ba.Push(128)
    for pi = 1 to padZero
        ba.Push(0)
    end for
    bitLen = t * 8
    ba.Push(bitLen and 255)
    ba.Push(Int(bitLen / 256) and 255)
    ba.Push(Int(bitLen / 65536) and 255)
    ba.Push(Int(bitLen / 16777216) and 255)
    for pi = 1 to 4
        ba.Push(0)
    end for

    kLo = [42104,46934,28891,52974,4015,50730,17939,38145,39128,63407,23473,55230,4386,29075,17294,2081,9570,45888,23121,51114,4189,5203,59009,64456,52710,2006,3463,5357,59653,41976,729,19594,14658,63105,24866,14348,59972,53161,19296,48240,32454,10234,12421,7429,53305,39397,31992,22117,8772,65431,9127,41017,22979,52370,50301,24017,32335,59104,17172,4513,32386,62005,53947,54161]
    kHi = [55146,59591,9248,49597,62844,18311,43056,64838,27008,35652,65535,35164,27536,64920,42617,18868,63006,49216,9822,59830,54831,580,55457,59347,8673,49975,62677,17754,43491,64751,26479,36138,65530,34673,28061,64997,42174,19422,63163,48831,10395,60065,54383,1160,55764,59069,8098,50348,62505,17194,43924,64659,25947,36620,65516,34180,28584,65068,41729,19976,63315,48442,11687,60294]
    sArr = [7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21]
    gArr = [10,11,12,13,14,15,6,7,8,9,0,1,2,3,4,5, 1,6,11,0,5,10,15,4,9,14,3,8,13,2,7,12, 5,8,11,14,1,4,7,10,13,0,3,6,9,12,15,2, 0,7,14,5,12,3,10,1,8,15,6,13,4,11,2,9]
    pow2 = [1,2,4,8,16,32,64,128,256,512,1024,2048,4096,8192,16384,32768,65536]

    r = [[9089, 26437], [60889, 61389], [56574, 39098], [21622, 4146]]
    totalBytes = ba.Count()
    off = 0
    while off < totalBytes
        mArr = []
        for wi = 0 to 15
            bOff = off + (wi * 4)
            mArr.Push([ba[bOff] + ba[bOff + 1] * 256, ba[bOff + 2] + ba[bOff + 3] * 256])
        end for
        o = [r[0][0], r[0][1]]
        i = [r[1][0], r[1][1]]
        ll = [r[2][0], r[2][1]]
        u = [r[3][0], r[3][1]]
        for d = 0 to 63
            if d < 16
                f0 = ((i[0] and ll[0]) or (((not i[0]) and &hFFFF) and u[0])) and &hFFFF
                f1 = ((i[1] and ll[1]) or (((not i[1]) and &hFFFF) and u[1])) and &hFFFF
            else if d < 32
                f0 = ((u[0] and i[0]) or (((not u[0]) and &hFFFF) and ll[0])) and &hFFFF
                f1 = ((u[1] and i[1]) or (((not u[1]) and &hFFFF) and ll[1])) and &hFFFF
            else if d < 48
                f0 = LiveBitXor(LiveBitXor(i[0], ll[0]), u[0])
                f1 = LiveBitXor(LiveBitXor(i[1], ll[1]), u[1])
            else
                f0 = LiveBitXor(ll[0], (i[0] or ((not u[0]) and &hFFFF)) and &hFFFF)
                f1 = LiveBitXor(ll[1], (i[1] or ((not u[1]) and &hFFFF)) and &hFFFF)
            end if
            km = LivePairAdd([kLo[d], kHi[d]], mArr[gArr[d]])
            c = LivePairAdd(LivePairAdd([f0, f1], o), km)
            rot = LiveRotl(c, sArr[d], pow2)
            nxt = LivePairAdd(i, rot)
            o = u
            u = ll
            ll = i
            i = nxt
        end for
        r[0] = LivePairAdd(r[0], o)
        r[1] = LivePairAdd(r[1], i)
        r[2] = LivePairAdd(r[2], ll)
        r[3] = LivePairAdd(r[3], u)
        off = off + 64
    end while
    hex = ""
    for wi = 0 to 3
        lo = r[wi][0] : hi = r[wi][1]
        for each bv in [lo and 255, Int(lo / 256) and 255, hi and 255, Int(hi / 256) and 255]
            hex = hex + LCase(Right("0" + StrI(bv, 16), 2))
        end for
    end for
    return hex
end function
function StreamHeaders(k as Object, contentAuth as String, license as String) as Object
    h = {}
    if k.streamHeaders <> invalid
        for each name in k.streamHeaders
            h[name] = k.streamHeaders[name]
        end for
    end if
    h["Content-Auth"]    = contentAuth
    h["Content-License"] = license
    return h
end function
function HostOf(mainAddr as String) as String
    h = mainAddr.Replace("https://", "").Replace("http://", "")
    sp = Instr(1, h, "/")
    if sp > 0 then h = Left(h, sp - 1)
    return h
end function
sub OnVodUrlSet(event as Object)
    url = event.GetData()
    if url = invalid or url = "" or url <> m.top.vodUrl then return
    RetireProxyForVod()
    ClosePlayerMenu()
    m.vodGen = m.vodGen + 1
    m.top.menuActionGeneration = m.vodGen
    RetireVodSelection()
    m.vodVariants = []
    m.vodUrls = invalid
    m.vodUrlHeaders = invalid
    m.vodDuration = 0
    m.vodUrlIdx = 0
    m.playingVod = false
    m.vodIgnoreTerminal = false
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.vodVariantIdx = 0
    m.autoAudioPicked = false
    m.manualAudioSet = false
    SetVodPlaybackState("PLAYBACK_LOADING")
    ClearPlaybackError()
    m.osdMode = "vod"
    m.liveOsd.visible = false
    m.osdTitle.text = m.top.vodTitle
    m.osdCategory.text = "VOD"
    m.osdProgram.text = "Reproduciendo"
    m.osdChNumber.text = ""
    if m.vodCoverPoster <> invalid then m.vodCoverPoster.uri = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = false
    m.liveBadgeLbl.visible = false
    PlayUrl(url, invalid, false, StreamFormatForUrl(url))
end sub
function ObserveVideoRenderer(renderer as Object, requireState = false as Boolean) as Boolean
    hasEpoch = renderer.HasField("playbackNoticeEpoch")
    if not hasEpoch then hasEpoch = renderer.AddField("playbackNoticeEpoch", "integer", false)
    stateWithEpoch = false
    if hasEpoch then stateWithEpoch = renderer.ObserveField("state", "OnVideoState", ["playbackNoticeEpoch"])
    observesState = stateWithEpoch
    if observesState <> true then observesState = renderer.ObserveField("state", "OnVideoState")
    if requireState and observesState <> true then return false
    m.videoStateHasNoticeEpoch = stateWithEpoch
    m.audioTracksHaveNoticeEpoch = false
    m.currentAudioTrackHasNoticeEpoch = false
    m.availableSubtitleTracksHasNoticeEpoch = false
    m.currentSubtitleTrackHasNoticeEpoch = false
    m.globalCaptionModeHasNoticeEpoch = false
    m.audioFormatHasNoticeEpoch = false
    m.videoFormatHasNoticeEpoch = false
    m.positionHasNoticeEpoch = false
    m.videoBufferingHasNoticeEpoch = false
    if hasEpoch
        m.availableSubtitleTracksHasNoticeEpoch = renderer.ObserveField("availableSubtitleTracks", "OnCaptionProjectionChanged", ["playbackNoticeEpoch"])
        m.currentSubtitleTrackHasNoticeEpoch = renderer.ObserveField("currentSubtitleTrack", "OnCaptionProjectionChanged", ["playbackNoticeEpoch"])
        m.globalCaptionModeHasNoticeEpoch = renderer.ObserveField("globalCaptionMode", "OnCaptionProjectionChanged", ["playbackNoticeEpoch"])
        m.currentAudioTrackHasNoticeEpoch = renderer.ObserveField("currentAudioTrack", "OnCurrentAudioTrack", ["playbackNoticeEpoch"])
        m.audioTracksHaveNoticeEpoch = renderer.ObserveField("availableAudioTracks", "OnAvailableAudioTracks", ["playbackNoticeEpoch"])
        m.videoFormatHasNoticeEpoch = renderer.ObserveField("videoFormat", "OnVideoFormat", ["playbackNoticeEpoch"])
        m.audioFormatHasNoticeEpoch = renderer.ObserveField("audioFormat", "OnAudioFormat", ["playbackNoticeEpoch"])
        m.positionHasNoticeEpoch = renderer.ObserveField("position", "OnPosition", ["playbackNoticeEpoch"])
        if renderer.HasField("bufferingStatus") then m.videoBufferingHasNoticeEpoch = renderer.ObserveField("bufferingStatus", "OnVideoBufferingStatus", ["playbackNoticeEpoch"])
    end if
    if m.positionHasNoticeEpoch <> true then renderer.ObserveField("position", "OnPosition")
    if m.videoFormatHasNoticeEpoch <> true then renderer.ObserveField("videoFormat", "OnVideoFormat")
    if m.audioFormatHasNoticeEpoch <> true then renderer.ObserveField("audioFormat", "OnAudioFormat")
    if m.availableSubtitleTracksHasNoticeEpoch <> true then renderer.ObserveField("availableSubtitleTracks", "OnCaptionProjectionChanged")
    if m.currentSubtitleTrackHasNoticeEpoch <> true then renderer.ObserveField("currentSubtitleTrack", "OnCaptionProjectionChanged")
    if m.globalCaptionModeHasNoticeEpoch <> true then renderer.ObserveField("globalCaptionMode", "OnCaptionProjectionChanged")
    if m.currentAudioTrackHasNoticeEpoch <> true then renderer.ObserveField("currentAudioTrack", "OnCurrentAudioTrack")
    if m.audioTracksHaveNoticeEpoch <> true then renderer.ObserveField("availableAudioTracks", "OnAvailableAudioTracks")
    return observesState = true
end function

function RenewTerminalVodRenderer() as Boolean
    previous = m.video
    replacement = CreateObject("roSGNode", "Video")
    if replacement = invalid then return false
    replacement.width = previous.width
    replacement.height = previous.height
    replacement.translation = previous.translation
    replacement.enableUI = false
    replacement.enableTrickPlay = false
    index = -1
    for i = 0 to m.videoFrame.GetChildCount() - 1
        child = m.videoFrame.GetChild(i)
        if child <> invalid and child.IsSameNode(previous)
            index = i
            exit for
        end if
    end for
    if index < 0 then return false
    ' La sustitución sólo toma posesión si puede informar su estado.
    if not ObserveVideoRenderer(replacement, true) then return false
    m.video = invalid
    if previous.HasField("bufferingStatus") then previous.UnobserveField("bufferingStatus")
    for each field in ["state", "position", "videoFormat", "audioFormat", "availableAudioTracks", "currentAudioTrack", "availableSubtitleTracks", "currentSubtitleTrack", "globalCaptionMode"]
        previous.UnobserveField(field)
    end for
    if not m.videoFrame.ReplaceChild(replacement, index)
        if replacement.HasField("bufferingStatus") then replacement.UnobserveField("bufferingStatus")
        for each field in ["state", "position", "videoFormat", "audioFormat", "availableAudioTracks", "currentAudioTrack", "availableSubtitleTracks", "currentSubtitleTrack", "globalCaptionMode"]
            replacement.UnobserveField(field)
        end for
        m.video = previous
        ObserveVideoRenderer(previous)
        return false
    end if
    m.video = replacement
    m.vodNativeDurationConfirmed = false
    m.vodSourceInstalled = false
    m.vodIgnoreTerminal = true
    previous.control = "stop"
    previous.content = invalid
    previous.visible = false
    replacement.id = "video"
    return true
end function

sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "" as String)
    if m.vodNextEpisodeProjectionEnabled = true then ClearVodNearEndNotice()
    m.vodManualSeek = invalid
    m.vodPostSeekSample = invalid
    m.vodPauseIntent = invalid
    m.vodDeferredSourceChoice = invalid
    if m.vodRetainedPause <> invalid then CancelVodRetainedPause()
    if m.vodSeekBubble <> invalid then ClearVodSeekIntent()
    if fmt = ""
        ' El contexto explícito del llamador prevalece; sólo una ruta MPD cambia el valor Live.
        fmt = "hls"
        if isLive and StreamFormatForUrl(url, "") = "dash" then fmt = "dash"
    end if
    m.liveSourceObservedLoad = false
    RetireVodWatchdog()
    m.vodRetryProgress = invalid
    directVod = not isLive and m.osdMode = "vod" and fmt <> "ts"
    directVod = directVod and m.bridgeUsed <> true and m.playingBridge <> true and m.tsProxyTask = invalid
    currentTitle = m.top.vodContentId
    currentSeries = m.top.vodSeriesContentId
    identifiableVod = directVod and currentTitle <> invalid and currentTitle <> ""
    if identifiableVod
        identifiableVod = m.vodVariants <> invalid and m.vodVariants.Count() > 0
    end if
    if m.video.state = "error" or m.video.state = "finished"
        renewed = false
        if m.video.state = "error" and identifiableVod and m.videoFrame <> invalid
            if m.rendererVodTitle = currentTitle and m.rendererVodSeries = currentSeries
                if m.manualAudioSet <> true and m.preserveSubsOnPlay <> true and m.subLangIdx < 0
                    if SafeStr(m.nativeSubTrack) = "" and m.vodRetrySeek = invalid and (m.pendingVodSeek = invalid or m.pendingVodSeek = 0)
                        renewed = RenewTerminalVodRenderer()
                    end if
                end if
            end if
        end if
        if not renewed then m.video.control = "stop"
    end if
    ' Cada fuente usa su propio contexto HTTP, incluso sin encabezados.
    agent = CreateObject("roHttpAgent")
    if agent <> invalid
        agent.SetCertificatesFile("common:/certs/ca-bundle.crt")
        if headers <> invalid
            agent.InitClientCertificates()
            agent.SetHeaders(headers)
        end if
        m.video.SetHttpAgent(agent)
    end if
    content = CreateObject("roSGNode", "ContentNode")
    content.url          = url
    content.streamformat = fmt
    content.live = isLive
    handoffFormat = LCase(fmt.Trim())
    if handoffFormat <> "mp4" and handoffFormat <> "hls" and handoffFormat <> "ts" and handoffFormat <> "dash" and handoffFormat <> "mkv" and handoffFormat <> "smooth" then handoffFormat = "unknown"
    ' Conservar el intento de reproducción consumido por la cronología heredada.
    intentMode = "false"
    if isLive then intentMode = "true"
    print "[XuperPlay] isLive=" + intentMode + " fmt=" + handoffFormat
    if isLive
        content.playStart = 0
        m.video.enableTrickPlay = false
    else
        m.video.enableTrickPlay = true
        m.video.notificationInterval = 0.1
        if m.vodDuration > 0 then content.length = m.vodDuration
    end if
    ' Una recuperación nativa con el mismo título conserva el recurso SRT
    ' vigente; otro título o un índice sin recurso no hereda la selección.
    if identifiableVod and m.preserveSubsOnPlay <> true and m.vodRetrySeek <> invalid
        if m.vodRetrySeek.generation = m.vodGen and (m.vodRetrySeek.attempt = invalid or m.vodRetrySeek.attempt = m.audioMenuPlaybackSerial) and m.rendererVodTitle = currentTitle and m.rendererVodSeries = currentSeries
            if Type(m.vodSubs) = "roArray" and m.subLangIdx <> invalid
                if m.subLangIdx >= 0 and m.subLangIdx < m.vodSubs.Count()
                    selectedSub = m.vodSubs[m.subLangIdx]
                    if Type(selectedSub) = "roAssociativeArray"
                        urlKind = Type(selectedSub.url)
                        if (urlKind = "String" or urlKind = "roString") and selectedSub.url <> "" then m.preserveSubsOnPlay = true
                    end if
                end if
            end if
        end if
    end if
    if not isLive and m.preserveSubsOnPlay = true and m.subLabel <> invalid and m.subShadow <> invalid then RenderSubAt(invalid)
    if not isLive and not m.preserveSubsOnPlay
        SubOff()
        m.subLangIdx = -1      ' -1 = subtítulos apagados
    end if
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.audioIdx = 0
    if not isLive
        m.progressFill.width = 0
        m.progressFill.visible = true
        UpdateVodProgress(0)
    end if
    if isLive then m.acceptLiveVideoEvents = true
    if m.top.displayMode = "fullscreen" then ApplyScreenFormat()
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    if m.vodRetrySeek <> invalid then BindVodRetrySeek(isLive)
    ' Cada fuente debe aportar sus propias observaciones de Video.
    m.top.detectedVideoFormat = ""
    m.top.detectedAudioFormat = ""
    m.rendererVodTitle = invalid
    m.rendererVodSeries = invalid
    if identifiableVod
        m.rendererVodTitle = currentTitle
        m.rendererVodSeries = currentSeries
    end if
    ' Sólo se pueden identificar avisos encolados antes del cambio de fuente.
    if m.videoStateHasNoticeEpoch = true or m.audioTracksHaveNoticeEpoch = true or m.currentAudioTrackHasNoticeEpoch = true or m.availableSubtitleTracksHasNoticeEpoch = true or m.currentSubtitleTrackHasNoticeEpoch = true or m.globalCaptionModeHasNoticeEpoch = true or m.audioFormatHasNoticeEpoch = true or m.videoFormatHasNoticeEpoch = true or m.positionHasNoticeEpoch = true or m.videoBufferingHasNoticeEpoch = true
        m.video.playbackNoticeEpoch = m.video.playbackNoticeEpoch + 1
    end if
    m.vodPreviousNativeDuration = m.video.duration
    m.vodNativeDurationConfirmed = false
    m.vodWatchPriorDuration = m.video.duration
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    m.video.content = content
    if not isLive then m.vodSourceInstalled = true
    SetPlaybackUiState("loading")
    m.video.control = "play"
    if not isLive
        ' Registra el traspaso a Video, no la descarga ni el primer cuadro.
        print "XPR_NATIVE_VOD_HANDOFF"
        if m.osdMode = "vod" and m.playingBridge <> true and m.bridgeUsed <> true
            ' Formato solicitado y códec declarado; no acreditan decodificación.
            declaredCodec = "unknown"
            if Type(m.vodVariants) = "roArray" and m.vodVariantIdx <> invalid
                if m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
                    declaration = m.vodVariants[m.vodVariantIdx].codec
                    if Type(declaration) = "String" or Type(declaration) = "roString"
                        declaredTokens = {"h.264/avc":"avc", "h.265/hevc":"hevc", "av1":"av1", "vp9":"vp9", "mpeg-2":"mpeg2"}
                        token = declaredTokens[LCase(declaration.Trim())]
                        if token <> invalid then declaredCodec = token
                    end if
                end if
            end if
            print "XPR_VOD_TRACE " + FormatJson({stage:"handoff", codec:declaredCodec, format:handoffFormat})
        end if
        ArmVodWatchdog("startup")
    end if
    if not m.menuOpen then ShowOSD()
end sub
sub BindVodRetrySeek(isLive as Boolean)
    retry = m.vodRetrySeek
    if retry = invalid then return
    if isLive or m.bridgeUsed = true or retry.generation <> m.vodGen or retry.attempt <> invalid
        m.vodRetrySeek = invalid
        return
    end if
    retry.attempt = m.audioMenuPlaybackSerial
    retry.previousDuration = m.video.duration
    m.vodRetrySeek = retry
end sub

sub ApplyVodRetrySeek()
    retry = m.vodRetrySeek
    if retry = invalid or m.osdMode <> "vod" or m.vodSourceInstalled <> true then return
    if retry.generation <> m.vodGen or retry.attempt <> m.audioMenuPlaybackSerial
        m.vodRetrySeek = invalid
        return
    end if
    if m.video.state <> "playing" or m.video.content = invalid then return
    duration = m.video.duration
    if duration = invalid or duration <= 0
        retry.previousDuration = invalid
        m.vodRetrySeek = retry
        return
    end if
    ' Si Video conserva la duración anterior, el aviso no acredita un nuevo límite.
    if retry.previousDuration <> invalid and duration = retry.previousDuration then return
    m.vodRetrySeek = invalid
    target = retry.position
    lastSafePosition = Int(duration) - 2
    if target > lastSafePosition then target = lastSafePosition
    if target > 0
        if m.vodWatchTimer <> invalid and m.vodWatchTimer.watchKind = "startup"
            m.vodStartupSeekAnchor = target
            m.vodStartupSeekSample = invalid
        end if
        m.video.seek = target
    end if
end sub

function CurPos() as Integer
    p = m.video.position
    if p = invalid then return 0
    return Int(p)
end function
sub FlashAV(msg as String)
    m.avInfo.text = msg
    m.avInfo.visible = true
    ShowOSD()
    if m.avTimer <> invalid
        m.avTimer.UnobserveField("fire")
        m.avTimer.control = "stop"
    end if
    m.avTimer = CreateObject("roSGNode", "Timer")
    m.avTimer.duration = 3
    m.avTimer.repeat = false
    m.avTimer.ObserveField("fire", "HideAV")
    m.avTimer.control = "start"
end sub
sub HideAV(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.avTimer = invalid then return
    if not timer.IsSameNode(m.avTimer) then return
    ClearAvFeedback()
end sub
sub ClearAvFeedback()
    timer = m.avTimer
    m.avTimer = invalid
    if timer <> invalid
        timer.UnobserveField("fire")
        timer.control = "stop"
    end if
    if m.avInfo <> invalid then m.avInfo.visible = false
end sub
sub OnLiveNavigationAvailable()
    if m.liveNavigationHints = invalid then return
    ' El controlador propietario declara la capacidad; no inferirla a
    ' partir del canal, categoría, origen de catálogo o menú precedente.
    m.liveNavigationHints.visible = m.top.liveNavigationAvailable = true
end sub
sub ShowOSD()
    if m.menuOpen = true
        ' Un diálogo captura la superficie, incluso si FlashAV o poke
        ' solicitan los controles desde un aviso de pista o transporte.
        m.osd.visible = false
        m.liveOsd.visible = false
        RetireOsdTimer()
        return
    end if
    if m.top.displayMode = "embedded" or m.top.displayMode = "vod-mini"
        m.osd.visible = false
        m.liveOsd.visible = false
        return
    end if
    if m.osdMode = "live"
        m.osd.visible = false
        if m.liveNavigationHints <> invalid then OnLiveNavigationAvailable()
        m.liveOsd.visible = true
    else
        m.liveOsd.visible = false
        UpdateClock(invalid)
        UpdateVodOsdMeta()
        UpdateVodProgress(CurPos())
        if m.vodSeekBackHint <> invalid and m.vodSeekForwardHint <> invalid
            interval = SeekIntervalPreference().ToStr() + " s"
            m.vodSeekBackHint.text = "Retroceder " + interval
            m.vodSeekForwardHint.text = "Adelantar " + interval
        end if
        if Type(m.top) = "roSGNode" or m.vodControlHighlight <> invalid then RefreshVodControlSurface()
        m.osd.visible = true
        vdLog = 0
        if m.video <> invalid and m.video.duration <> invalid then vdLog = m.video.duration
        print "[XuperOSD] pos="; CurPos(); " vodDur="; m.vodDuration; " videoDur="; vdLog
    end if
    RetireOsdTimer()
    if m.osdMode = "vod" and m.video <> invalid and m.video.state = "paused"
        return
    end if
    ArmOsdTimer()
end sub
sub ArmOsdTimer()
    m.osdTimer = CreateObject("roSGNode", "Timer")
    if m.osdTimer = invalid then return
    m.osdTimer.duration = 4.5
    m.osdTimer.repeat   = false
    m.osdTimer.ObserveField("fire", "HideOSD")
    m.osdTimer.control  = "start"
end sub
sub UpdateClock(event as Object)
    t = CreateObject("roDateTime")
    t.ToLocalTime()
    m.osdClock.text = FormatClock12h(t)
end sub
sub RetireOsdTimer()
    previousTimer = m.osdTimer
    m.osdTimer = invalid
    if previousTimer <> invalid
        previousTimer.UnobserveField("fire")
        previousTimer.control = "stop"
    end if
end sub
sub HideOSD(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.osdTimer = invalid then return
    if not timer.IsSameNode(m.osdTimer) then return
    m.vodControlIndex = invalid
    if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
    m.osd.visible = false
    m.liveOsd.visible = false
end sub
sub OnVideoState(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.video = invalid then return
    if not src.IsSameNode(m.video) then return
    if m.videoStateHasNoticeEpoch = true
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    if m.osdMode = "vod"
        ' Sólo un nuevo intento explícito puede volver a abrir un VOD terminal.
        if m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return
        ' El video sigue siendo de la sesión previa hasta la respuesta.
        if m.bridgeTask <> invalid then return
    end if
    state = event.GetData()
    if m.osdMode = "vod" and m.vodIgnoreTerminal and m.vodSourceInstalled = false
        if state = "playing" or state = "buffering" or state = "paused" then return
    end if
    if state = "error" and m.osdMode = "vod" and m.vodPlaybackState = "PLAYBACK_LOADING"
        if m.video.content = invalid then return
    end if
    currentState = m.video.state
    ' Un aviso en cola no debe proyectar otro estado sobre el Video actual.
    if state = "paused" or state = "buffering"
        if currentState <> state then return
    else if state = "playing" or state = "stopped" or state = "closed" or state = "finished"
        if currentState <> invalid and currentState <> state then return
    end if
    if state = "error" and currentState <> invalid and currentState <> state then return
    if m.osdMode = "live" and not m.acceptLiveVideoEvents then return
    elapsed = 0
    if m.playStartedAt > 0 then elapsed = CreateObject("roDateTime").AsSeconds() - m.playStartedAt
    opLabel = "LIVE"
    opGen = m.liveGen
    if m.osdMode = "vod"
        opLabel = "VOD"
        opGen = m.vodGen
    end if
    previousState = m.previousVideoState
    m.previousVideoState = state
    if m.osdMode = "vod" and m.vodIgnoreTerminal
        if state = "error" and (m.vodSourceInstalled <> true or currentState <> "error") then return
        if state = "finished" or state = "stopped" or state = "closed" then return
    end if
    ' No esperar otro aviso de posición cuando Video deja de proyectar.
    ' La pausa confirmada conserva el cuadro y sus subtítulos asociados.
    if m.osdMode = "vod" and m.subLabel <> invalid and m.subShadow <> invalid
        if state = "buffering" or state = "error" or state = "finished" or state = "stopped" or state = "closed"
            RenderSubAt(invalid)
        end if
    end if
    if m.vodNextEpisodeProjectionEnabled = true and state <> "playing" then ClearVodNearEndNotice()
    if m.vodDeferredSourceChoice <> invalid and state <> "paused" then m.vodDeferredSourceChoice = invalid
    if m.vodRetainedPause <> invalid and m.videoStateHasNoticeEpoch = true
        ApplyVodRetainedPauseNotice(src, state, noticeInfo.playbacknoticeepoch)
    end if
    if m.vodPauseIntent <> invalid
        intent = m.vodPauseIntent
        now = CreateObject("roDateTime").AsSeconds()
        current = m.osdMode = "vod" and m.vodSourceInstalled = true and intent.generation = m.vodGen and intent.attempt = m.audioMenuPlaybackSerial
        current = current and now >= intent.issuedAt and now - intent.issuedAt < 3
        if not current or state = "error" or state = "finished" or state = "stopped" or state = "closed"
            m.vodPauseIntent = invalid
        else if state = intent.expected
            m.vodPauseIntent = invalid
            if intent.feedback = true
                if state = "paused" then FlashAV("Pausa") else FlashAV("Reproduciendo")
            end if
        end if
    end if
    legacyMode = ""
    if m.osdMode = "live" then legacyMode = "live"
    if m.osdMode = "vod" and m.vodSourceInstalled = true and m.video.content <> invalid then legacyMode = "vod"
    if legacyMode <> "" and state = currentState
        if state = "playing"
            print "[XuperVideo] state=playing mode=" + legacyMode
        else if state = "error"
            legacyLine = "[XuperVideo] state=error mode=" + legacyMode
            errorCode = m.video.errorCode
            if Type(errorCode) = "Integer" or Type(errorCode) = "roInt" or Type(errorCode) = "roInteger"
                if errorCode >= -999999999 and errorCode <= 999999999 then legacyLine = legacyLine + " errCode= " + errorCode.ToStr()
            end if
            print legacyLine
        end if
    end if
    if m.osdMode = "vod" and m.vodSourceInstalled = true and m.video.content <> invalid and m.playingBridge <> true and m.bridgeUsed <> true
        ' Los avisos repetidos no agregan una nueva observación.
        if state = currentState and state <> previousState and (state = "buffering" or state = "playing" or state = "paused" or state = "error" or state = "finished" or state = "stopped" or state = "closed")
            observedCodec = "unknown"
            observedAudio = "unknown"
            observedVideoFormat = m.video.videoFormat
            observedAudioFormat = m.video.audioFormat
            if Type(observedVideoFormat) = "String" or Type(observedVideoFormat) = "roString"
                videoTokens = {"avc":"avc", "h264":"avc", "h.264":"avc", "h.264/avc":"avc", "hevc":"hevc", "h265":"hevc", "h.265":"hevc", "h.265/hevc":"hevc", "av1":"av1", "vp9":"vp9", "mpeg2":"mpeg2", "mpeg-2":"mpeg2"}
                videoToken = videoTokens[LCase(observedVideoFormat.Trim())]
                if videoToken <> invalid then observedCodec = videoToken
            end if
            if Type(observedAudioFormat) = "String" or Type(observedAudioFormat) = "roString"
                audioTokens = {"aac":"aac", "aac_adif":"aac", "aac_adts":"aac", "aac_latm":"aac", "ac-3":"ac3", "ac3":"ac3", "ec-3":"eac3", "e-ac-3":"eac3", "eac3":"eac3", "mp3":"mp3", "opus":"opus", "vorbis":"vorbis", "flac":"flac", "pcm":"pcm"}
                audioToken = audioTokens[LCase(observedAudioFormat.Trim())]
                if audioToken <> invalid then observedAudio = audioToken
            end if
            print "XPR_VOD_TRACE " + FormatJson({stage:"video", state:state, codec:observedCodec, audio_codec:observedAudio})
        end if
    end if
    if m.osdMode = "vod" and (state = "buffering" or state = "playing") then m.vodIgnoreTerminal = false
    if m.osdMode = "vod"
        if state = "buffering"
            ArmVodWatchdog("buffering")
        else if state = "playing"
            ' Un aviso de reproducción sin avance no confirma el arranque.
            resumePending = m.vodStartupSeekAnchor <> invalid or m.vodRetrySeek <> invalid or (m.pendingVodSeek <> invalid and m.pendingVodSeek > 0)
            positionMissing = m.video.position = invalid and m.playingBridge <> true and m.bridgeUsed <> true
            nativeSource = m.playingBridge <> true and m.bridgeUsed <> true
            if previousState = "paused" and m.vodWatchTimer = invalid and m.vodSourceInstalled = true and (nativeSource or positionMissing or m.video.position = 0)
                progress = m.vodRetryProgress
                advanced = false
                if progress <> invalid
                    advanced = progress.generation = m.vodGen and progress.attempt = m.audioMenuPlaybackSerial and progress.position > 0
                end if
                if not advanced then ArmVodWatchdog("startup")
            else if m.vodWatchTimer <> invalid and m.vodWatchTimer.watchKind <> "buffering"
                if m.vodWatchTimer.watchKind <> "startup"
                    RetireVodWatchdog()
                else if not resumePending and m.vodStartupRetainedPosition = invalid
                    ' Un estado playing con una sola posición positiva no
                    ' confirma la continuidad ni reinicia el plazo de inicio.
                    if m.vodStartupFreshSample = invalid and m.video.position <> invalid and m.video.position > 0
                        m.vodStartupFreshSample = m.video.position
                    end if
                end if
            end if
        else if state = "paused" or state = "error" or state = "finished" or state = "stopped" or state = "closed"
            RetireVodWatchdog()
        end if
    end if
    accessError = false
    if state = "error" and m.osdMode = "vod"
        info = m.video.errorInfo
        if Type(info) = "roAssociativeArray"
            category = LCase(SafeStr(info.category).Trim())
            ' HTTP no acredita su estado de respuesta: errcode es interno.
            ' No buscar otra ruta ante acceso denegado o diagnóstico ambiguo.
            accessError = category = "drm" or category = "http"
        end if
    end if
    if state = "error" and m.osdMode = "vod" and m.playingVod = true and not accessError and IsFormatError()
        CapturePlaybackError()
        m.playingVod = false
        if m.vodAltProbeClock <> invalid and m.vodAltProbeGeneration = m.vodGen and Type(m.vodUrls) = "roArray"
            nextRoute = m.vodUrlIdx + 1
            if nextRoute < m.vodUrls.Count()
                ProbeVodAlternateRoute(nextRoute, "format")
                return
            end if
        end if
        if TryNextVodVariant("format") then return
        if m.tsProxyTask <> invalid then StopTsProxy()
        if m.vodDurTask <> invalid then StopVodDurTask()
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
    if state = "error" and m.osdMode = "vod" and m.playingVod = true and m.vodUrls <> invalid and not accessError
        m.vodUrlIdx = m.vodUrlIdx + 1
        if m.vodUrlIdx < m.vodUrls.Count()
            SetPlaybackUiState("loading")
            alternateUrl = LCase(SafeStr(m.vodUrls[m.vodUrlIdx]))
            if Left(alternateUrl, 7) = "http://" or Left(alternateUrl, 8) = "https://"
                if StreamFormatForUrl(alternateUrl, "") = ""
                    ProbeVodAlternateRoute(m.vodUrlIdx)
                    return
                end if
            end if
            PlayVodUrlAt(m.vodUrlIdx)
            return
        end if
        if m.vodAltProbeClock <> invalid and m.vodAltProbeGeneration = m.vodGen
            ProbeVodAlternateRoute(m.vodUrlIdx)
            return
        end if
        if TryNextVodVariant("hosts_agotados") then return
    end if
    liveInterrupted = false
    if m.osdMode = "live"
        if (state = "playing" or state = "buffering") and currentState = state and m.video.content <> invalid
            m.liveSourceObservedLoad = true
        else if state = "stopped" or state = "closed"
            ' Exige una señal del intento actual antes de gastar otra fuente.
            liveInterrupted = m.videoStateHasNoticeEpoch = true and m.liveSourceObservedLoad = true and currentState = state and m.video.content <> invalid
            m.liveSourceObservedLoad = false
        else if state = "error" or state = "finished"
            m.liveSourceObservedLoad = false
        end if
    end if
    if state = "error" and currentState = "error" and m.osdMode = "live" and m.videoStateHasNoticeEpoch = true
        if m.liveBackupUrls = invalid or m.liveBackupUrls.Count() = 0
            proxyOwner = m.proxyTask
            if proxyOwner <> invalid and m.video.content <> invalid
                loopbackUrl = LiveProxyPlaybackUrl()
                if proxyOwner.generation = m.liveGen and proxyOwner.warmPrimaryNeedsNative = true and m.video.content.url = loopbackUrl
                    primaryUrl = proxyOwner.srcUrl
                    primaryHeaders = proxyOwner.headers
                    if primaryUrl <> invalid and primaryUrl <> "" and Type(primaryHeaders) = "roAssociativeArray"
                        RetireProxyForVod()
                        SetPlaybackUiState("loading")
                        PlayUrl(primaryUrl, primaryHeaders)
                        return
                    end if
                end if
            end if
        end if
    end if
    if (state = "error" or liveInterrupted) and m.osdMode = "live" and m.liveBackupUrls <> invalid and m.liveBackupUrls.Count() > 0
        fallbackIndex = 0
        if m.videoStateHasNoticeEpoch = true and m.proxyTask <> invalid and m.video.content <> invalid
            contentUrl = m.video.content.url
            if contentUrl <> invalid and contentUrl <> ""
                localProxyUrl = LiveProxyPlaybackUrl()
                if contentUrl = localProxyUrl
                    if m.proxyTask.generation = m.liveGen and m.liveBackupHeaders <> invalid
                        preferredUrl = m.proxyTask.nativeRecoveryUrl
                        if preferredUrl <> invalid and preferredUrl <> "" and m.liveBackupHeaders.Count() = m.liveBackupUrls.Count()
                            matchIndex = -1
                            matchCount = 0
                            for i = 0 to m.liveBackupUrls.Count() - 1
                                if m.liveBackupUrls[i] = preferredUrl
                                    matchIndex = i
                                    matchCount = matchCount + 1
                                end if
                            end for
                            if matchCount = 1
                                if Type(m.liveBackupHeaders[matchIndex]) = "roAssociativeArray" then fallbackIndex = matchIndex
                            end if
                        end if
                    end if
                end if
            end if
        end if
        nextLiveUrl = m.liveBackupUrls[fallbackIndex]
        m.liveBackupUrls.Delete(fallbackIndex)
        nextLiveHeaders = m.streamHeaders
        if m.liveBackupHeaders <> invalid and m.liveBackupHeaders.Count() > 0
            nextLiveHeaders = m.liveBackupHeaders[fallbackIndex]
            m.liveBackupHeaders.Delete(fallbackIndex)
        end if
        if nextLiveUrl <> invalid and nextLiveUrl <> ""
            RetireProxyForVod()
            SetPlaybackUiState("loading")
            PlayUrl(nextLiveUrl, nextLiveHeaders)
            return
        end if
    end if
    if m.vodWatchProgressConfirmed <> invalid and (state = "paused" or state = "finished")
        FinalizeVodWatchProgress(state, CreateObject("roDateTime").AsSeconds())
    end if
    if state = "playing" or state = "error" or state = "closed" then m.playingVod = false
    if m.osdMode = "vod"
        if state = "error" or state = "finished" or state = "stopped" or state = "closed"
            m.vodRetrySeek = invalid
            m.vodManualSeek = invalid
            m.vodPostSeekSample = invalid
        end if
        if state = "playing"
            SetVodPlaybackState("PLAYBACK_PLAYING")
        else if state = "error"
            CapturePlaybackError()
            if m.tsProxyTask <> invalid then StopTsProxy()
            if m.vodDurTask <> invalid then StopVodDurTask()
            SetVodPlaybackState("PLAYBACK_FAILED")
        else if state = "finished"
            if m.tsProxyTask <> invalid then StopTsProxy()
            if m.vodDurTask <> invalid then StopVodDurTask()
            SetVodPlaybackState("PLAYBACK_FINISHED")
        end if
    end if
    if state = "playing"
        m.uiPaused = false
        AutoSelectSpanishAudio()
        if m.osdMode = "vod" and m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
            seekTarget = m.pendingVodSeek
            m.pendingVodSeek = 0
            m.vodRetrySeek = invalid
            duration = m.video.duration
            if duration <> invalid and duration > 0
                lastSafePosition = Int(duration) - 2
                if seekTarget > lastSafePosition then seekTarget = lastSafePosition
            end if
            if seekTarget > 0
                if m.vodWatchTimer <> invalid and m.vodWatchTimer.watchKind = "startup"
                    m.vodStartupSeekAnchor = seekTarget
                    ' Una posición retenida no acredita haber llegado al destino.
                    m.vodStartupSeekOrigin = m.video.position
                    if m.vodStartupSeekOrigin = seekTarget then m.vodStartupSeekOrigin = invalid
                    m.vodStartupSeekSample = invalid
                end if
                m.video.seek = seekTarget
            end if
        end if
        if m.vodRetrySeek <> invalid then ApplyVodRetrySeek()
        if m.osdMode = "vod" and m.osd.visible
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
            if m.osdTimer <> invalid or previousState = "paused"
                RetireOsdTimer()
                ArmOsdTimer()
            end if
        end if
    else if state = "paused" and m.osdMode = "vod"
        m.uiPaused = true
        if not m.menuOpen then ShowOSD()
    end if
    m.top.stateGeneration = m.liveGen
    m.top.state = state
    SetPlaybackUiState(state)
    if state = "playing" and m.menuOpen then RenderPlayerMenu()
end sub


sub OnPosition(event as Object)
    if m.osdMode = "vod"
        if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return
    end if
    if m.video = invalid or m.video.content = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    if m.positionHasNoticeEpoch = true
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    posn = event.GetData()
    if posn = invalid or posn <> m.video.position then return
    manualSeekWasPending = false
    manualSeekArrival = false
    if m.vodManualSeek <> invalid
        pending = m.vodManualSeek
        if m.osdMode = "vod" and m.vodSourceInstalled = true and pending.generation = m.vodGen and pending.attempt = m.audioMenuPlaybackSerial
            manualSeekWasPending = true
            now = CreateObject("roDateTime").AsSeconds()
            arrived = false
            if Abs(posn - pending.target) <= 2
                if pending.target = pending.origin and posn = pending.origin then arrived = true
                if pending.target > pending.origin and posn > pending.origin then arrived = true
                if pending.target < pending.origin and posn < pending.origin then arrived = true
            end if
            ' La llegada o el vencimiento no acreditan avance: la siguiente
            ' observación vigente puede iniciar la nueva muestra.
            if arrived and now >= pending.issuedAt and now - pending.issuedAt < 3 then manualSeekArrival = true
            if arrived or now < pending.issuedAt or now - pending.issuedAt >= 3
                m.vodManualSeek = invalid
                ' La muestra de llegada o vencimiento no prueba reproducción.
                m.vodPostSeekSample = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:posn}
            end if
        else
            m.vodManualSeek = invalid
        end if
    end if
    postSeekAwaitingAdvance = false
    if m.vodPostSeekSample <> invalid
        sample = m.vodPostSeekSample
        if m.osdMode <> "vod" or m.vodSourceInstalled <> true or sample.generation <> m.vodGen or sample.attempt <> m.audioMenuPlaybackSerial
            m.vodPostSeekSample = invalid
        else
            postSeekAwaitingAdvance = true
            if not manualSeekWasPending and m.video.state = "playing" and posn > sample.position
                postSeekAwaitingAdvance = false
                m.vodPostSeekSample = invalid
            else if m.video.state <> "playing" or posn < sample.position
                ' Las posiciones durante pausa/búfer son sólo referencia.
                sample.position = posn
                m.vodPostSeekSample = sample
            end if
        end if
    end if
    startupSeekConfirmed = false
    startupSeekBeforeNotice = m.vodStartupSeekAnchor
    resumeQueued = m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
    retryWasPending = m.vodRetrySeek <> invalid
    if retryWasPending then ApplyVodRetrySeek()
    if startupSeekBeforeNotice <> invalid and m.vodStartupSeekAnchor = startupSeekBeforeNotice and m.video.state = "playing"
        ' El primer aviso que alcanza el destino sólo acredita el salto.
        if m.vodStartupSeekSample = invalid
            nearTarget = Abs(posn - m.vodStartupSeekAnchor) <= 2
            origin = m.vodStartupSeekOrigin
            if origin <> invalid
                ' La tolerancia no puede aceptar un aviso que aún no cruzó el origen.
                if m.vodStartupSeekAnchor < origin
                    nearTarget = nearTarget and posn < origin
                else
                    nearTarget = nearTarget and posn > origin
                end if
            end if
            if nearTarget then m.vodStartupSeekSample = posn
        else if posn > m.vodStartupSeekSample
            RetireVodWatchdog()
            startupSeekConfirmed = true
        end if
    end if
    if m.osdMode = "vod" and m.vodWatchTimer <> invalid and m.video.state = "buffering"
        if m.vodWatchTimer.watchKind = "buffering" and m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
            ' La posición recibida durante buffering no acredita reproducción.
            ' Conservarla como referencia, sin reiniciar el plazo ni el seek.
            if m.vodRebufferSeekTarget = invalid then m.vodRebufferPosition = posn
        end if
    end if
    if m.osdMode = "vod" and m.vodWatchTimer <> invalid and m.video.state = "playing"
        if m.vodWatchTimer.watchKind = "startup" and m.vodStartupRetainedPosition <> invalid
            if not resumeQueued and startupSeekBeforeNotice = invalid and m.vodStartupSeekAnchor = invalid and m.vodRetrySeek = invalid
                if posn < m.vodStartupRetainedPosition
                    m.vodStartupRetainedPosition = posn
                else if posn > m.vodStartupRetainedPosition
                    RetireVodWatchdog()
                end if
            end if
        else if m.vodWatchTimer.watchKind = "startup" and m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
            if not resumeQueued and startupSeekBeforeNotice = invalid and m.vodStartupSeekAnchor = invalid and m.vodRetrySeek = invalid and not manualSeekWasPending
                if posn > 0
                    if m.vodStartupFreshSample = invalid or posn < m.vodStartupFreshSample
                        m.vodStartupFreshSample = posn
                    else if posn >= m.vodStartupFreshSample + 1
                        RetireVodWatchdog()
                    end if
                end if
            end if
        else if m.vodWatchTimer.watchKind = "buffering" and m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
            if m.vodRebufferSeekTarget <> invalid
                if m.vodRebufferSeekSample = invalid
                    ' Llegar al destino no acredita un avance en reproducción.
                    nearTarget = Abs(posn - m.vodRebufferSeekTarget) <= 2
                    origin = m.vodRebufferPosition
                    if origin <> invalid
                        if m.vodRebufferSeekTarget = origin
                            ' Una inversión del seek puede volver al origen.
                            ' Conservar sólo la llegada exacta como referencia.
                            nearTarget = posn = origin
                        else if m.vodRebufferSeekTarget < origin
                            nearTarget = nearTarget and posn < origin
                        else
                            nearTarget = nearTarget and posn > origin
                        end if
                    end if
                    if nearTarget then m.vodRebufferSeekSample = posn
                else if posn > m.vodRebufferSeekSample
                    RetireVodWatchdog()
                end if
            else if m.vodRebufferPosition = invalid
                ' El primer reloj disponible es referencia, no avance.
                ' Mantener el plazo original hasta otra muestra posterior.
                if posn >= 0 then m.vodRebufferPosition = posn
            else if posn > m.vodRebufferPosition
                RetireVodWatchdog()
            else if posn < m.vodRebufferPosition and not manualSeekWasPending and not postSeekAwaitingAdvance and not resumeQueued and not retryWasPending
                ' HLS/DASH puede corregir un reloj especulativo al salir del búfer.
                ' Sólo reanclar al reloj actual si no retrocede más allá del avance
                ' acreditado del mismo título/intento; aún requiere otra muestra.
                format = SafeStr(m.video.content.streamformat)
                if m.vodSourceInstalled = true and m.playingBridge <> true and m.bridgeUsed <> true and m.tsProxyTask = invalid and (format = "hls" or format = "dash")
                    snapshot = GetVodRetrySnapshot()
                    if snapshot <> invalid and posn >= snapshot.position
                        ' El contexto solicitado puede adelantarse a los campos del renderer.
                        ' La película no necesita una serie, pero sí una identidad de título.
                        if SafeStr(m.rendererVodTitle) = snapshot.contentId and SafeStr(m.rendererVodSeries) = snapshot.seriesId
                            m.vodRebufferPosition = posn
                        end if
                    end if
                end if
            end if
        end if
    end if
    startupWatchPending = false
    rebufferWatchPending = false
    if m.vodWatchTimer <> invalid
        startupWatchPending = m.vodWatchTimer.watchKind = "startup" and m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
        rebufferWatchPending = m.vodWatchTimer.watchKind = "buffering" and m.vodWatchTimer.vodGeneration = m.vodGen and m.vodWatchTimer.playbackAttempt = m.audioMenuPlaybackSerial
    end if
    if not startupWatchPending and not rebufferWatchPending and (not postSeekAwaitingAdvance or manualSeekArrival) and (not manualSeekWasPending or manualSeekArrival) and m.osdMode = "vod" and m.vodSourceInstalled = true and m.video.state = "playing" and m.vodPlaybackState = "PLAYBACK_PLAYING"
        if m.vodAltProbeClock <> invalid and m.vodAltProbeGeneration = m.vodGen and m.playingBridge <> true and m.bridgeUsed <> true
            if startupSeekConfirmed
                ' El aterrizaje y el avance posterior ya acreditaron el ciclo.
                m.vodAltProbeClock = invalid
                m.vodAltProbeGeneration = invalid
                m.vodAltProbeProgress = invalid
            else if posn > 0 and startupSeekBeforeNotice = invalid and m.vodStartupSeekAnchor = invalid and m.vodRetrySeek = invalid and m.vodStartupRetainedPosition = invalid
                if m.pendingVodSeek = invalid or m.pendingVodSeek <= 0
                    sample = m.vodAltProbeProgress
                    if manualSeekArrival or sample = invalid or sample.generation <> m.vodGen or sample.attempt <> m.audioMenuPlaybackSerial
                        m.vodAltProbeProgress = {generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:posn}
                    else if posn > sample.position
                        ' Sólo el avance del intento actual cierra el ciclo de rescate.
                        m.vodAltProbeClock = invalid
                        m.vodAltProbeGeneration = invalid
                        m.vodAltProbeProgress = invalid
                    end if
                end if
            end if
        end if
    end if
    if not startupWatchPending and not rebufferWatchPending and not postSeekAwaitingAdvance and not manualSeekWasPending and m.osdMode = "vod" and m.video.state = "playing" and m.vodSourceInstalled = true and m.vodPlaybackState = "PLAYBACK_PLAYING" and m.vodStartupSeekAnchor = invalid and m.vodStartupRetainedPosition = invalid and not resumeQueued and not retryWasPending
        ' La posición de Bridge puede ser relativa al inicio de su sesión.
        if m.playingBridge <> true and m.bridgeUsed <> true
            title = SafeStr(m.top.vodContentId)
            series = SafeStr(m.top.vodSeriesContentId)
            ' Los campos del próximo título pueden adelantarse al cambio de Video.
            rendererOwnsTitle = m.rendererVodTitle = invalid or (title = SafeStr(m.rendererVodTitle) and series = SafeStr(m.rendererVodSeries))
            if rendererOwnsTitle
                sample = { contentId:title, seriesId:series,
                    generation:m.vodGen, attempt:m.audioMenuPlaybackSerial, position:Int(posn) }
                m.vodRetryProgress = sample
                if m.video.state = "playing"
                    if m.rendererVodTitle = title and m.rendererVodSeries = series
                        duration = m.video.duration
                        if duration = invalid or duration <> m.vodWatchPriorDuration
                            m.vodWatchPriorDuration = invalid
                            sample.duration = duration
                        end if
                    end if
                    ObserveVodWatchProgress(sample, CreateObject("roDateTime").AsSeconds())
                end if
            end if
        end if
    end if
    if m.vodNextEpisodeProjectionEnabled = true then RefreshVodNearEndNotice()
    if m.autoAudioPicked <> true and m.manualAudioSet <> true and posn < 15
        AutoSelectSpanishAudio()
    end if
    RenderSubAt(posn)
    if not m.osd.visible or m.osdMode <> "vod" then return
    UpdateVodProgress(posn)
end sub
function FmtTime(s as Integer) as String
    if s < 0 then s = 0
    h = s \ 3600
    mn = (s mod 3600) \ 60
    sec = s mod 60
    ss = sec.ToStr()
    if sec < 10 then ss = "0" + ss
    if h > 0
        mm = mn.ToStr()
        if mn < 10 then mm = "0" + mm
        return h.ToStr() + ":" + mm + ":" + ss
    end if
    return mn.ToStr() + ":" + ss
end function
function GetVodRetrySnapshot() as Dynamic
    progress = m.vodRetryProgress
    if progress = invalid or m.osdMode <> "vod" then return invalid
    if progress.generation <> m.vodGen or progress.attempt <> m.audioMenuPlaybackSerial then return invalid
    if progress.contentId = "" or progress.contentId <> SafeStr(m.top.vodContentId) then return invalid
    if progress.seriesId <> SafeStr(m.top.vodSeriesContentId) or progress.position <= 0 then return invalid
    return progress
end function
sub OnControlChanged(event as Object)
    if event.GetData() = "stop"
        m.vodNativeDurationConfirmed = false
        if m.vodNextEpisodeProjectionEnabled = true then ClearVodNearEndNotice()
        m.vodManualSeek = invalid
        m.vodPostSeekSample = invalid
        m.vodPauseIntent = invalid
        m.vodDeferredSourceChoice = invalid
        m.vodWatchAttemptScope = invalid
        m.vodPlaybackCatalogContext = invalid
        if m.vodRetainedPause <> invalid then CancelVodRetainedPause()
        if m.vodSeekBubble <> invalid then ClearVodSeekIntent()
        if m.vodWatchProgressConfirmed <> invalid then FinalizeVodWatchProgress("stop", CreateObject("roDateTime").AsSeconds())
        m.vodWatchProgressConfirmed = invalid
        m.vodWatchProgressSample = invalid
        m.vodControlIndex = invalid
        if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
        m.vodObservedRouteFormat = invalid
        retiringProbe = m.probeTask
        m.probeTask = invalid
        m.vodProbeAlternateIndex = invalid
        if m.vodAltProbeDeadline <> invalid then RetireVodAlternateProbeDeadline()
        m.acceptLiveVideoEvents = false
        m.liveSourceObservedLoad = false
        RetireOsdTimer()
        m.osd.visible = false
        m.liveOsd.visible = false
        ClearAvFeedback()
        RetireVodWatchdog()
        SetPlaybackUiState("none")
        ClosePlayerMenu()
        if m.osdMode = "vod"
            m.vodVariants = []
            m.tsSelectable = false
            m.tsAudioTracks = invalid
        end if
        m.vodRetryProgress = invalid
        m.vodRetrySeek = invalid
        m.pendingVodSeek = 0
        m.preserveSubsOnPlay = false
        m.vodGen = m.vodGen + 1
        m.top.menuActionGeneration = m.vodGen
        m.liveGen = m.liveGen + 1
        if m.vodPlaybackState <> "PLAYBACK_FAILED" then SetVodPlaybackState("PLAYBACK_CANCELLED")
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        if m.licTask <> invalid then m.licTask.control = "STOP"
        if retiringProbe <> invalid then retiringProbe.control = "STOP"
        if m.bridgeTask <> invalid then m.bridgeTask.control = "STOP"
        StopTsProxy()
        StopVodDurTask()
        RetireVodFallbackTimer()
        m.slbTask = invalid
        m.licTask = invalid
        m.bridgeTask = invalid
        m.vodIgnoreTerminal = false
        m.video.control = "stop"
        m.video.content = invalid
        ResetSubContent()
        m.nativeSubTrack = ""
        if m.bridgeUsed
            m.bridgeUsed = false
            m.playingBridge = false
            ' Sin SID, la solicitud pendiente no identifica al productor remoto.
            if SafeStr(m.bridgeSid) <> ""
                StopPcBridge()
            else
                m.bridgeSessionHost = ""
            end if
        end if
        RetireProxyForVod()
    end if
end sub
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
    m.top.vodPlaybackState = value
end sub
sub ClearPlaybackError()
    m.top.lastErrorCode = 0
    m.top.lastErrorMessage = ""
    m.top.lastErrorDetail = ""
end sub
sub CapturePlaybackError()
    m.top.lastErrorCode = m.video.errorCode
    m.top.lastErrorMessage = SafeStr(m.video.errorMsg)
    detail = ""
    if m.video.HasField("errorStr") then detail = SafeStr(m.video.GetField("errorStr"))
    if detail = "" and m.video.HasField("errorInfo") then detail = SafeStr(m.video.GetField("errorInfo"))
    m.top.lastErrorDetail = detail
end sub
sub OnPoke(event as Object)
    if not m.menuOpen then ShowOSD()
end sub

function LoadPlayerPrefInt(key as String, defVal as Integer, minVal as Integer, maxVal as Integer) as Integer
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    raw = SafeStr(reg.Read(key)).Trim()
    if raw = "" then return defVal
    v = CoerceInteger(raw)
    if v < minVal or v > maxVal then return defVal
    return v
end function

sub SavePlayerPrefInt(key as String, value as Integer)
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    reg.Write(key, value.ToStr())
    reg.Flush()
end sub

function SubSizeConfigs() as Object
    return [
        { name: "Normal",     px: 38 },
        { name: "Grande",     px: 46 },
        { name: "Muy grande", px: 54 }
    ]
end function

sub ApplySubSize()
    if m.subLabel = invalid or m.subShadow = invalid then return
    if m.subSizeIdx = invalid or m.subSizeIdx < 0 or m.subSizeIdx > 2 then m.subSizeIdx = 1
    font = CreateLocalSubtitleFont(m.subSizeIdx)
    if font = invalid then return
    m.subLabel.font = font
    m.subShadow.font = font
end sub

function CreateLocalSubtitleFont(index as Integer) as Dynamic
    configs = SubSizeConfigs()
    if index < 0 or index >= configs.Count() then return invalid
    font = CreateObject("roSGNode", "Font")
    if font = invalid then return invalid
    font.uri = "font:BoldSystemFontFile"
    font.size = configs[index].px
    return font
end function

sub SetLocalSubtitleSize(index as Dynamic)
    kind = Type(index)
    if kind <> "Integer" and kind <> "roInt" then return
    if m.subLabel = invalid or m.subShadow = invalid then return
    font = CreateLocalSubtitleFont(index)
    if font = invalid
        FlashAV("No se pudo aplicar el tamaño de subtítulos")
        return
    end if
    if not SaveSubtitleSizePreference(index)
        FlashAV("No se pudo guardar el tamaño de subtítulos")
        return
    end if
    m.subSizeIdx = index
    m.subLabel.font = font
    m.subShadow.font = font
    configs = SubSizeConfigs()
    FlashAV("Tamaño subtítulos locales: " + configs[index].name)
end sub

sub LoadLocalSubtitlePresentationPreferences()
    m.subOffset = SubtitleOffsetPreference()
    m.subSizeIdx = SubtitleSizePreference()
    ApplySubSize()
end sub

function OpenPlayerMenu(mode = "" as String) as Boolean
    if SafeStr(m.top.displayMode) = "embedded" or SafeStr(m.top.displayMode) = "vod-mini" then return false
    m.vodControlIndex = invalid
    if m.vodControlHighlight <> invalid then m.vodControlHighlight.visible = false
    if mode <> ""
        m.menuMode = mode
    else
        m.menuMode = Tern(m.osdMode = "live", "live", "vod")
    end if
    m.menuOpen = true
    m.menuSubMode = ""
    m.menuCursor = 0
    m.menuSubCursor = 0
    m.top.menuOpen = true
    if m.playbackStatus <> invalid then m.playbackStatus.hint = ""
    if m.osdMode = "vod" and m.playbackUiState <> invalid then SetPlaybackUiState(m.playbackUiState)
    m.osd.visible = false
    m.liveOsd.visible = false
    RetireOsdTimer()
    RenderPlayerMenu()
    return true
end function

function ClosePlayerMenu(dummy = "" as Dynamic) as Boolean
    if m.playerMenu <> invalid
        m.playerMenu.visible = false
        m.playerMenu.RemoveChildren(m.playerMenu.GetChildren(-1, 0))
    end if
    m.menuOpen = false
    m.menuSubMode = ""
    m.menuAudioKey = ""
    m.menuAudioDirty = false
    m.menuSubtitleKey = ""
    m.menuSubtitleDirty = false
    m.top.menuOpen = false
    if m.osdMode = "vod" and m.playbackUiState <> invalid then SetPlaybackUiState(m.playbackUiState)
    return true
end function

function FormatMenuText(s as String, px as Integer, bold as Boolean) as Object
    f = CreateObject("roSGNode", "Font")
    f.uri = Tern(bold, "font:BoldSystemFontFile", "font:SystemFontFile")
    f.size = px
    return f
end function

function GetActiveAudioTrackId() as String
    return ResolveEffectiveNativeAudioTrack(m.video)
end function

function VodQualityShort(v as Object) as String
    if v = invalid then return "Automática"
    h = 0
    if v.height <> invalid then h = Int(v.height)
    if h >= 2000 then return "2160p (4K)"
    if h >= 1400 then return "1440p (QHD)"
    if h >= 1000 then return "1080p (Full HD)"
    if h >= 700 then return "720p (HD)"
    if h >= 450 then return "480p (SD)"
    if h > 0 then return h.ToStr() + "p"
    qualityText = SafeStr(v.quality).Trim()
    if qualityText <> "" then return qualityText
    return "Automática"
end function

function VodQualityOptionLabel(v as Object, includeAudio = false as Boolean) as String
    parts = [VodQualityShort(v)]
    c = SafeStr(v.codec).Trim()
    if c <> "" then parts.Push(c)
    if includeAudio
        aud = SafeStr(v.audioInfo).Trim()
        if aud <> "" then parts.Push(LangName(aud))
    end if
    out = ""
    for each p in parts
        if out <> "" then out = out + " · "
        out = out + p
    end for
    return out
end function

function VodVariantLabel(v as Object) as String
    parts = []
    aud = SafeStr(v.audioInfo).Trim()
    if aud <> "" then parts.Push(LangName(aud))
    qualityText = SafeStr(v.quality).Trim()
    if qualityText <> ""
        parts.Push(qualityText)
    else if v.height <> invalid and v.height > 0
        parts.Push(v.height.ToStr() + "p")
    end if
    c = SafeStr(v.codec).Trim()
    if c <> "" then parts.Push(c)
    if parts.Count() = 0 then return "Pista principal"
    out = ""
    for each p in parts
        if out <> "" then out = out + " · "
        out = out + p
    end for
    return out
end function

function VodMenuSourcePending() as Boolean
    if m.osdMode <> "vod" then return false
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return false
    if m.probeTask <> invalid or m.bridgeTask <> invalid or m.vodFallbackTimer <> invalid or m.slbTask <> invalid or m.licTask <> invalid then return true
    if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return true
    return m.vodPlaybackState = "PLAYBACK_LOADING" or m.playbackUiState = "loading" or m.playbackUiState = "recovering"
end function

function GetAudioChoices() as Object
    if m.osdMode = "live" and m.acceptLiveVideoEvents = false then return [{kind:"pending",label:"Actualizando pistas…",active:false}]
    if VodMenuSourcePending() then return [{kind:"pending", label:"Actualizando pistas…", active:false}]
    if NativeAudioSelectionRetired(m.video) then return [{kind:"unavailable",trackId:"",label:"Pistas no disponibles",active:false}]
    items = []
    at = invalid
    if m.video <> invalid then at = m.video.availableAudioTracks
    ' La solicitud de pista no acredita la pista efectiva en ningún medio.
    curTrack = ResolveEffectiveNativeAudioTrack(m.video, false)
    if Type(at) = "roArray"
        identityCounts = CreateObject("roAssociativeArray")
        identityCounts.SetModeCaseSensitive()
        for each track in at
            trackId = NativeAudioTrackId(track)
            if trackId <> ""
                if not identityCounts.DoesExist(trackId) then identityCounts[trackId] = 0
                identityCounts[trackId] += 1
            end if
        end for
        varTokens = invalid
        useOrdinalMetadata = false
        idx = 0
        for each t in at
            tid = NativeAudioTrackId(t)
            ' El ciclo rápido debe avanzar a una identidad distinta y seleccionable.
            duplicate = identityCounts.DoesExist(tid) and identityCounts[tid] > 1
            for each choice in items
                if choice.trackId = tid then duplicate = true : exit for
            end for
            if tid <> "" and not duplicate
                lang = NativeAudioFieldText(t.Language)
                if lang.Trim() = "" or LCase(lang.Trim()) = "und"
                    lang = ""
                    if varTokens = invalid
                        varTokens = VodVariantAudioTokens()
                        useOrdinalMetadata = NativeAudioOrdinalMetadataMatches(at, varTokens)
                    end if
                    if useOrdinalMetadata then lang = varTokens[idx]
                end if
                tName = NativeAudioFieldText(t.Name)
                lbl = ""
                if lang <> "" then lbl = LangName(lang)
                if tName <> "" and LCase(tName) <> LCase(lbl)
                    if lbl <> "" then lbl = lbl + " (" + tName + ")" else lbl = tName
                end if
                if lbl = "" then lbl = "Audio " + (idx + 1).ToStr()
                isAct = (tid <> "" and tid = curTrack)
                items.Push({ kind: "native", trackId: tid, label: lbl, active: isAct })
            end if
            idx = idx + 1
        end for
    end if
    ' Dos pistas del mismo idioma pueden ser independientes. Mostrar un
    ' ordinal de presentación sin cambiar la identidad de selección.
    labels = {}
    for each item in items
        if not labels.DoesExist(item.label) then labels[item.label] = 0
        labels[item.label]++
    end for
    for i = 0 to items.Count() - 1
        item = items[i]
        if labels[item.label] > 1 then item.label += " · Pista " + (i + 1).ToStr()
    end for
    if items.Count() <= 1 and m.osdMode = "vod" and m.tsSelectable = true and m.playingBridge <> true
        tsList = m.tsAudioTracks
        ' El catálogo describe idiomas, no un inventario de pistas del transporte.
        if Type(tsList) = "roArray" and tsList.Count() > 1
            curTsIdx = m.tsActiveAudioIdx
            tsItems = []
            pidCounts = {}
            for each track in tsList
                if Type(track) = "roAssociativeArray"
                    pid = NativeAudioFieldText(track.pid)
                    if pid <> ""
                        if not pidCounts.DoesExist(pid) then pidCounts[pid] = 0
                        pidCounts[pid] += 1
                    end if
                end if
            end for
            for ti = 0 to tsList.Count() - 1
                tk = tsList[ti]
                if Type(tk) = "roAssociativeArray"
                    pid = NativeAudioFieldText(tk.pid)
                    if pid = "" or pidCounts[pid] = 1
                        tLang = NativeAudioFieldText(tk.lang)
                        tLbl = SingleLangName(tLang)
                        if tLbl = "" or tLbl = "Idioma" or LCase(tLang.Trim()) = "und" then tLbl = "Audio " + (ti + 1).ToStr()
                        tsItems.Push({
                            kind: "tsidx",
                            idx: ti,
                            label: tLbl + " (Pista " + (ti + 1).ToStr() + ")",
                            active: (ti = curTsIdx)
                        })
                    end if
                end if
            end for
            if tsItems.Count() > 0 then return tsItems
        end if
    end if
    ' Conservar sólo las etiquetas del último inventario nativo válido del
    ' mismo intento; nunca ofrecer IDs retirados como opciones seleccionables.
    ownedRoster = m.osdMode = "vod" and m.vodSourceInstalled = true and m.vodGen <> invalid and m.audioMenuPlaybackSerial <> invalid
    if ownedRoster
        saved = m.nativeAudioMenuRoster
        if saved <> invalid
            if saved.generation <> m.vodGen or saved.attempt <> m.audioMenuPlaybackSerial
                m.nativeAudioMenuRoster = invalid
                saved = invalid
            end if
        end if
        if items.Count() > 1
            menuLabels = []
            for each item in items
                menuLabels.Push(item.label)
            end for
            m.nativeAudioMenuRoster = {generation:m.vodGen,attempt:m.audioMenuPlaybackSerial,labels:menuLabels}
        else if items.Count() = 0 and saved <> invalid and m.video <> invalid
            reportedFormat = LCase(NativeAudioFieldText(m.video.audioFormat).Trim())
            if reportedFormat = "none"
                m.nativeAudioMenuRoster = invalid
            else
                for each label in saved.labels
                    items.Push({kind:"pending",trackId:"",label:label + " · Actualizando…",active:false})
                end for
                return items
            end if
        else if items.Count() = 1
            ' Un inventario explícito de una pista sí es seleccionable.
            m.nativeAudioMenuRoster = invalid
        end if
    else
        m.nativeAudioMenuRoster = invalid
    end if
    if items.Count() = 0
        lblDef = "Por defecto"
        if m.video <> invalid
            ' Video.audioFormat identifica el audio observado, no el idioma.
            token = LCase(NativeAudioFieldText(m.video.audioFormat).Trim())
            if token = "none" then return [{kind:"unavailable", trackId:"", label:"Sin audio reproducible", active:false}]
            if token <> ""
                formats = {aac:"AAC", aac_adif:"AAC", aac_adts:"AAC", aac_latm:"AAC", ac3:"AC3", ac4:"AC4", alac:"ALAC", dts:"DTS", eac3:"EAC3", flac:"FLAC", mat:"MAT", mp3:"MP3", pcm:"PCM", vorbis:"Vorbis", wma:"WMA", wmapro:"WMA Pro"}
                formatLabel = formats[token]
                if formatLabel = invalid then formatLabel = "Códec sin confirmar"
                lblDef = "Por defecto (" + formatLabel + ")"
            end if
        end if
        items.Push({ kind: "none", trackId: "", label: lblDef, active: true })
    end if
    return items
end function

function GetQualityChoices() as Object
    if VodMenuSourcePending() then return [{kind:"pending", label:"Actualizando calidad…", active:false}]
    items = []
    rejected = false
    if m.osdMode = "vod" and m.probeTask = invalid and m.vodVariants <> invalid and m.vodVariants.Count() > 0
        seenMc = {}
        audSeen = {}
        curMc = ""
        if m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            curMc = SafeStr(m.vodVariants[m.vodVariantIdx].mediaCode)
        end if
        for each vAud in m.vodVariants
            aKey = SafeStr(vAud.audioInfo).Trim()
            if aKey <> "" then audSeen[aKey] = true
        end for
        includeAudio = (audSeen.Count() > 1)
        for i = 0 to m.vodVariants.Count() - 1
            v = m.vodVariants[i]
            mc = SafeStr(v.mediaCode)
            if mc <> "" and seenMc[mc] = invalid
                seenMc[mc] = true
                h = 0
                if v.height <> invalid then h = Int(v.height)
                codec = SafeStr(v.codec).Trim()
                supported = Hardware_VariantSupported(m.hardwareInfo, codec, h)
                if supported = false
                    rejected = true
                else
                    label = VodQualityOptionLabel(v, includeAudio)
                    if codec = ""
                        label = label + " · Códec sin confirmar"
                    else if supported = invalid
                        label = label + " · Compatibilidad sin confirmar"
                    end if
                    sc = 0
                    if v.score <> invalid then sc = Int(v.score)
                    items.Push({
                        kind: "variant",
                        varIdx: i,
                        height: h,
                        score: sc,
                        shortLabel: VodQualityShort(v),
                        label: label,
                        active: (mc = curMc)
                    })
                end if
            end if
        end for
        n = items.Count()
        if n > 1
            for a = 0 to n - 2
                for b = a + 1 to n - 1
                    swap = false
                    if items[b].height > items[a].height
                        swap = true
                    else if items[b].height = items[a].height and items[b].score < items[a].score
                        swap = true
                    end if
                    if swap
                        tmp = items[a]
                        items[a] = items[b]
                        items[b] = tmp
                    end if
                end for
            end for
        end if
    end if
    if items.Count() = 0
        if rejected then return [{kind:"unavailable", height:0, shortLabel:"Sin opciones compatibles", label:"Sin opciones compatibles", active:false}]
        fmtInfo = SafeStr(m.video.videoFormat)
        lbl = "Automática"
        if fmtInfo <> "" then lbl = Hardware_CodecLabel(fmtInfo)
        if lbl = "" then lbl = fmtInfo
        items.Push({ kind: "none", height: 0, shortLabel: lbl, label: lbl + " (Única disponible)", active: true })
    else if items.Count() = 1
        items[0].label = SafeStr(items[0].label) + " (Única disponible)"
    end if
    return items
end function

function GetSubCfgChoices() as Object
    cfgs = SubSizeConfigs()
    sign = "+"
    if m.subOffset < 0 then sign = ""
    curSync = sign + Str(m.subOffset).Trim() + "s"
    items = [
        { kind: "sync", delta: -1.0, label: "Sync -1.0s  (Actual: " + curSync + ")", active: false },
        { kind: "sync", delta: -0.5, label: "Sync -0.5s  (Actual: " + curSync + ")", active: false },
        { kind: "sync", delta:  0.5, label: "Sync +0.5s  (Actual: " + curSync + ")", active: false },
        { kind: "sync", delta:  1.0, label: "Sync +1.0s  (Actual: " + curSync + ")", active: false },
        { kind: "syncReset", label: "Reiniciar sync (0.0s)", active: (Abs(m.subOffset) < 0.05) }
    ]
    for i = 0 to cfgs.Count() - 1
        items.Push({
            kind: "subsize",
            idx: i,
            label: "Tamaño: " + cfgs[i].name + " (" + cfgs[i].px.ToStr() + "pt)",
            active: (i = m.subSizeIdx)
        })
    end for
    return items
end function

function GetSubListForMode(subMode as String) as Object
    if subMode = "audio" then return GetAudioChoices()
    if subMode = "subs" then return GetSubChoices()
    if subMode = "quality" then return GetQualityChoices()
    if subMode = "subcfg" then return GetSubCfgChoices()
    if subMode = "screen"
        fmts = ScreenFormats()
        out = []
        for i = 0 to fmts.Count() - 1
            out.Push({ kind: "screen", idx: i, label: fmts[i].name, active: (i = m.screenModeIdx) })
        end for
        return out
    end if
    return []
end function

function QueueVodPausedSourceChoice(kind as String, index as Integer, choice = invalid as Dynamic) as Boolean
    if m.top = invalid or m.video = invalid then return false
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true or m.video.state <> "paused" or m.video.content = invalid then return false
    if m.top.vodContentId = invalid or m.top.vodContentId = "" then return false
    if m.rendererVodTitle <> m.top.vodContentId or m.rendererVodSeries <> m.top.vodSeriesContentId then return false
    m.vodDeferredSourceChoice = {kind:kind,index:index,choice:choice,renderer:m.video,generation:m.vodGen,attempt:m.audioMenuPlaybackSerial,contentId:m.top.vodContentId,seriesId:m.top.vodSeriesContentId,variant:m.vodVariantIdx,route:m.vodUrlIdx}
    FlashAV("Cambio pendiente; pulsa reproducir")
    return true
end function

function ResumeDeferredVodSourceChoice() as Boolean
    choice = m.vodDeferredSourceChoice
    m.vodDeferredSourceChoice = invalid
    if choice = invalid or m.top = invalid or m.video = invalid then return false
    if m.osdMode <> "vod" or m.vodSourceInstalled <> true or m.video.state <> "paused" or m.video.content = invalid then return false
    if not choice.renderer.IsSameNode(m.video) then return false
    if choice.generation <> m.vodGen or choice.attempt <> m.audioMenuPlaybackSerial then return false
    if choice.contentId <> m.top.vodContentId or choice.seriesId <> m.top.vodSeriesContentId then return false
    if choice.contentId <> m.rendererVodTitle or choice.seriesId <> m.rendererVodSeries then return false
    if choice.variant <> m.vodVariantIdx or choice.route <> m.vodUrlIdx then return false
    dispatch = {accepted:false}
    if choice.kind = "quality"
        SwitchVodVariantByIndex(choice.index, invalid, true, dispatch)
        return dispatch.accepted
    else if choice.kind = "tsidx"
        if Type(m.tsAudioTracks) <> "roArray" then return false
        if choice.index < 0 or choice.index >= m.tsAudioTracks.Count() then return false
        if choice.choice.pid = "" or SafeStr(m.tsAudioTracks[choice.index].pid) <> choice.choice.pid then return false
        ApplyAudioChoice(choice.choice.item, true, dispatch)
        return dispatch.accepted
    end if
    return false
end function

function VodSourceSwitchPosition() as Integer
    pendingLanding = m.vodPostSeekSample <> invalid
    if pendingLanding then pendingLanding = m.vodPostSeekSample.generation = m.vodGen and m.vodPostSeekSample.attempt = m.audioMenuPlaybackSerial
    if m.vodManualSeek <> invalid or m.vodRetrySeek <> invalid or m.vodStartupSeekAnchor <> invalid or pendingLanding
        snapshot = GetVodRetrySnapshot()
        if snapshot <> invalid then return snapshot.position
        return 0
    end if
    return CurPos()
end function

sub SwitchVodVariantByIndex(targetIdx as Integer, audioLabel = invalid as Dynamic, resumeApproved = false as Boolean, dispatch = invalid as Dynamic)
    if m.probeTask <> invalid or VodMenuSourcePending() then return
    if m.vodVariants = invalid or targetIdx < 0 or targetIdx >= m.vodVariants.Count() then return
    if targetIdx = m.vodVariantIdx
        m.vodDeferredSourceChoice = invalid
        return
    end if
    vSel = m.vodVariants[targetIdx]
    codec = SafeStr(vSel.codec)
    supported = Hardware_VariantSupported(m.hardwareInfo, codec, vSel.height)
    if supported = false and ReadVideoBridgeHost() = ""
        if vSel.height <> invalid and vSel.height >= 2160
            FlashAV("La variante 4K no es compatible con este Roku")
        else
            FlashAV("Formato incompatible: " + codec)
        end if
        return
    end if
    if m.video <> invalid and m.video.state = "paused" and not resumeApproved
        if not QueueVodPausedSourceChoice("quality", targetIdx) then FlashAV("Cambio no disponible en pausa")
        return
    end if
    m.vodDeferredSourceChoice = invalid
    if dispatch <> invalid then dispatch.accepted = true
    if audioLabel <> invalid
        m.manualAudioSet = true
        FlashAV("Cambiando audio: " + SafeStr(audioLabel))
    end if
    cur = CurPos()
    if m.vodManualSeek <> invalid or m.vodRetrySeek <> invalid or m.vodStartupSeekAnchor <> invalid or m.vodPostSeekSample <> invalid then cur = VodSourceSwitchPosition()
    ' El cambio aceptado reemplaza el seek pendiente de la fuente retirada.
    m.pendingVodSeek = 0
    if cur > 3 then m.pendingVodSeek = cur
    m.preserveSubsOnPlay = (m.subLangIdx >= 0)
    m.vodAltProbeClock = invalid
    m.vodVariantIdx = targetIdx
    m.vodUrlIdx = 0
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.playingVod = false
    RetireVodSelection()
    if m.video <> invalid then m.video.control = "stop"
    SetVodPlaybackState("PLAYBACK_LOADING")
    SetPlaybackUiState("loading")
    ' Los formatos observados pertenecían al Video de la variante anterior.
    m.top.detectedVideoCodec = codec
    m.top.detectedVideoFormat = ""
    m.top.detectedAudioFormat = ""
    UpdateVodOsdMeta()
    if supported = false
        TryStartVodViaBridge(vSel)
    else
        PlayVodUrl()
    end if
end sub

sub ApplyAudioChoice(it as Object, resumeApproved = false as Boolean, dispatch = invalid as Dynamic)
    if it = invalid or it.kind = "pending" or it.kind = "variant" then return
    if (it.kind = "native" or it.kind = "tsidx") and NativeAudioSelectionRetired(m.video) then return
    if m.osdMode = "vod" and (it.kind = "native" or it.kind = "tsidx")
        if m.vodPlaybackCatalogContext <> invalid
            if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext() then return
        end if
        ' Las pistas están ligadas al Video que ya recibió contenido.
        if m.probeTask <> invalid or m.bridgeTask <> invalid or m.vodFallbackTimer <> invalid then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled <> true then return
    end if
    if it.kind = "native" and SafeStr(it.trackId) <> ""
        requested = SafeStr(it.trackId)
        ' El inventario vigente es la autoridad también al cambiar de canal.
        if m.video = invalid then return
        if m.osdMode = "live" and (m.video.content = invalid or m.acceptLiveVideoEvents = false) then return
        tracks = m.video.availableAudioTracks
        if Type(tracks) <> "roArray" then return
        matches = 0
        for each track in tracks
            if NativeAudioTrackId(track) = requested then matches += 1
        end for
        if matches <> 1 then return
        if m.osdMode = "vod"
            m.vodDeferredSourceChoice = invalid
            RememberNativeAudioRequest(requested)
        end if
        m.manualAudioSet = true
        m.video.audioTrack = requested
        prefix = "Audio: "
        ' El campo de solicitud no demuestra una salida efectiva.
        effective = m.video.currentAudioTrack
        effectiveId = NativeAudioFieldText(effective)
        if Type(effective) = "roAssociativeArray" then effectiveId = NativeAudioTrackId(effective)
        if effectiveId <> requested then prefix = "Audio solicitado: "
        FlashAV(prefix + SafeStr(it.label))
    else if it.kind = "tsidx" and it.idx <> invalid and m.tsSelectable = true
        selectedIndex = it.idx
        if m.osdMode = "vod"
            idxType = LCase(Type(it.idx))
            if idxType <> "integer" and idxType <> "roint" and idxType <> "rointeger" then return
            if Type(m.tsAudioTracks) <> "roArray" then return
            numericIndex# = it.idx
            if not (numericIndex# >= 0# and numericIndex# < m.tsAudioTracks.Count()) then return
            canonicalIndex% = numericIndex#
            if canonicalIndex% <> numericIndex# then return
            selectedIndex = canonicalIndex%
            chosenTrack = m.tsAudioTracks[selectedIndex]
            if Type(chosenTrack) <> "roAssociativeArray" then return
            chosenPid = NativeAudioFieldText(chosenTrack.pid)
            if chosenPid <> ""
                matches = 0
                for each track in m.tsAudioTracks
                    if Type(track) = "roAssociativeArray"
                        if NativeAudioFieldText(track.pid) = chosenPid then matches += 1
                    end if
                end for
                if matches <> 1 then return
            end if
            if m.video <> invalid and m.video.state = "paused" and not resumeApproved
                pid = SafeStr(m.tsAudioTracks[selectedIndex].pid)
                if pid = ""
                    FlashAV("Cambio no disponible en pausa")
                    return
                end if
                item = {kind:"tsidx",idx:selectedIndex,label:it.label}
                if not QueueVodPausedSourceChoice("tsidx", selectedIndex, {item:item,pid:pid}) then FlashAV("Cambio no disponible en pausa")
                return
            end if
            m.vodDeferredSourceChoice = invalid
            m.nativeAudioPreference = invalid
        end if
        m.manualAudioSet = true
        m.vodTargetAudioIdx = selectedIndex
        resumePos = CurPos()
        if m.vodManualSeek <> invalid or m.vodRetrySeek <> invalid or m.vodStartupSeekAnchor <> invalid or m.vodPostSeekSample <> invalid then resumePos = VodSourceSwitchPosition()
        m.pendingVodSeek = 0
        if resumePos > 3 then m.pendingVodSeek = resumePos
        m.preserveSubsOnPlay = true
        if dispatch <> invalid then dispatch.accepted = true
        FlashAV("Audio solicitado: " + SafeStr(it.label))
        PlayVodUrlAt(m.vodUrlIdx)
    else
        FlashAV("Audio único disponible")
    end if
end sub

sub ApplySubItemChoice(subMode as String, it as Object)
    if it = invalid or it.kind = "pending" or it.kind = "unavailable" then return
    if subMode = "audio"
        ApplyAudioChoice(it)
    else if subMode = "subs"
        ApplySubChoice(it)
    else if subMode = "quality"
        if VodMenuSourcePending() then return
        if it.kind = "variant" and it.varIdx <> invalid
            if m.video = invalid or m.video.state <> "paused" then FlashAV("Calidad: " + SafeStr(it.shortLabel))
            SwitchVodVariantByIndex(it.varIdx)
        else
            FlashAV(SafeStr(it.label))
        end if
    else if subMode = "screen"
        if SaveScreenModePreference(it.idx)
            m.screenModeIdx = ScreenModePreference()
            ApplyScreenFormat()
            FlashAV("Pantalla: " + SafeStr(it.label))
        else
            FlashAV("No se pudo guardar el formato de pantalla")
        end if
    else if subMode = "subcfg"
        if it.kind = "sync"
            NudgeSub(it.delta)
        else if it.kind = "syncReset"
            SetLocalSubtitleOffset(0.0)
        else if it.kind = "subsize"
            SetLocalSubtitleSize(it.idx)
        end if
    end if
end sub

sub QuickCycleRow(rowId as String, stepDir as Integer)
    if rowId = "screen"
        fmts = ScreenFormats()
        target = (m.screenModeIdx + stepDir + fmts.Count()) mod fmts.Count()
        if SaveScreenModePreference(target)
            m.screenModeIdx = ScreenModePreference()
            ApplyScreenFormat()
            FlashAV("Pantalla: " + fmts[m.screenModeIdx].name)
        else
            FlashAV("No se pudo guardar el formato de pantalla")
        end if
    else if rowId = "subcfg"
        NudgeSub(stepDir * 0.5)
    else if rowId = "audio" or rowId = "subs" or rowId = "quality"
        items = GetSubListForMode(rowId)
        if items.Count() = 1 and (items[0].kind = "pending" or items[0].kind = "unavailable") then return
        if items.Count() <= 1
            if rowId = "quality" then FlashAV("Solo " + ActiveLabelOf(items, "esta calidad") + " en este título")
            return
        end if
        curIdx = 0
        for i = 0 to items.Count() - 1
            if items[i].active = true then curIdx = i : exit for
        end for
        nxtIdx = (curIdx + stepDir + items.Count()) mod items.Count()
        ApplySubItemChoice(rowId, items[nxtIdx])
    end if
end sub

function AudioKeyPart(value as Dynamic) as String
    raw = SafeStr(value)
    return Len(raw).ToStr() + ":" + raw
end function

function AudioMenuKey(items as Object) as String
    key = AudioKeyPart(m.osdMode) + AudioKeyPart(m.vodGen) + AudioKeyPart(m.liveGen)
    key = key + AudioKeyPart(m.audioMenuPlaybackSerial)
    key = key + AudioKeyPart(m.vodVariantIdx) + AudioKeyPart(m.vodUrlIdx)
    for each item in items
        key = key + AudioKeyPart(item.kind) + AudioKeyPart(item.trackId)
        key = key + AudioKeyPart(item.idx) + AudioKeyPart(item.varIdx)
        key = key + AudioKeyPart(item.mediaCode) + AudioKeyPart(item.label)
    end for
    key = key + "|"
    if m.tsAudioTracks <> invalid
        for each track in m.tsAudioTracks
            key = key + AudioKeyPart(track.idx) + AudioKeyPart(track.pid) + AudioKeyPart(track.lang)
        end for
    end if
    return key
end function

function SubtitleMenuKey(items as Object) as String
    key = AudioKeyPart(m.audioMenuPlaybackSerial) + AudioKeyPart(m.liveGen) + AudioKeyPart(m.vodGen)
    for each item in items
        key = key + AudioKeyPart(item.kind) + AudioKeyPart(item.trackId)
        key = key + AudioKeyPart(item.idx) + AudioKeyPart(item.label) + AudioKeyPart(item.url)
    end for
    return key
end function

sub RememberSubtitleMenu()
    currentKey = SubtitleMenuKey(m.menuSubItems)
    if m.menuSubtitleKey <> invalid and m.menuSubtitleKey <> "" and m.menuSubtitleKey <> currentKey then m.menuSubtitleDirty = true
    m.menuSubtitleKey = currentKey
end sub

function HandleMenuKey(key as String) as Boolean
    if not m.menuOpen then return false
    if key = "options"
        ClosePlayerMenu()
        return true
    end if
    ' Play/Pausa físico conserva su contrato aunque haya un submenú abierto.
    if key = "play" and m.osdMode = "vod"
        pending = m.vodIgnoreTerminal = true and m.vodSourceInstalled = false
        TogglePlaybackPause(m.video, m.osdMode, pending, false)
        RenderPlayerMenu()
        return true
    end if
    if key = "play" then return true
    previousEpisodeAction = invalid
    previousRowId = invalid
    if key = "OK" and m.menuSubMode = "" and m.menuRows <> invalid and m.menuCursor >= 0 and m.menuCursor < m.menuRows.Count()
        previousRow = m.menuRows[m.menuCursor]
        previousRowId = previousRow.id
        if previousRow.id = "previousEpisode" or previousRow.id = "nextEpisode" or previousRow.id = "episodeList" then previousEpisodeAction = previousRow.episode
    end if
    m.menuRows = BuildPlayerMenuRows()
    if m.menuRows.Count() = 0 then return true
    if m.menuCursor >= m.menuRows.Count() then m.menuCursor = m.menuRows.Count() - 1
    if m.menuCursor < 0 then m.menuCursor = 0
    if previousRowId <> invalid and m.menuRows[m.menuCursor].id <> previousRowId
        RenderPlayerMenu()
        return true
    end if
    if previousEpisodeAction <> invalid
        currentRow = m.menuRows[m.menuCursor]
        if currentRow.episode = invalid or FormatJson(currentRow.episode) <> FormatJson(previousEpisodeAction)
            RenderPlayerMenu()
            return true
        end if
    end if

    if m.menuSubMode <> ""
        m.menuSubItems = GetSubListForMode(m.menuSubMode)
        if m.menuSubMode = "audio" and key = "OK"
            currentKey = AudioMenuKey(m.menuSubItems)
            if m.menuAudioDirty or m.menuAudioKey <> currentKey
                RenderPlayerMenu()
                m.menuAudioDirty = false
                return true
            end if
            if m.video = invalid or m.video.content = invalid then return true
        end if
        if m.menuSubMode = "subs" and key = "OK"
            if m.video = invalid or m.video.content = invalid then return true
            if m.menuSubtitleDirty = true or m.menuSubtitleKey <> SubtitleMenuKey(m.menuSubItems)
                RenderPlayerMenu()
                m.menuSubtitleDirty = false
                return true
            end if
        end if
        if m.menuSubItems.Count() = 0
            m.menuSubMode = ""
            RenderPlayerMenu()
            return true
        end if
        if m.menuSubCursor >= m.menuSubItems.Count() then m.menuSubCursor = m.menuSubItems.Count() - 1
        if m.menuSubCursor < 0 then m.menuSubCursor = 0

        trackPanel = m.osdMode = "vod" and (m.menuSubMode = "audio" or m.menuSubMode = "subs")
        if trackPanel and ((key = "right" and m.menuSubMode = "audio") or (key = "left" and m.menuSubMode = "subs"))
            if m.menuSubMode = "audio" then m.menuSubMode = "subs" else m.menuSubMode = "audio"
            m.menuSubItems = GetSubListForMode(m.menuSubMode)
            m.menuSubCursor = 0
            for i = 0 to m.menuSubItems.Count() - 1
                if m.menuSubItems[i].active = true then m.menuSubCursor = i : exit for
            end for
            m.menuAudioDirty = false
            m.menuSubtitleDirty = false
            RenderPlayerMenu()
            return true
        end if
        if trackPanel and (key = "left" or key = "right") then return true
        if key = "back" or key = "left"
            m.menuSubMode = ""
            RenderPlayerMenu()
            return true
        else if key = "up"
            m.menuSubCursor = (m.menuSubCursor - 1 + m.menuSubItems.Count()) mod m.menuSubItems.Count()
            RenderPlayerMenu()
            m.menuAudioDirty = false
            m.menuSubtitleDirty = false
            return true
        else if key = "down"
            m.menuSubCursor = (m.menuSubCursor + 1) mod m.menuSubItems.Count()
            RenderPlayerMenu()
            m.menuAudioDirty = false
            m.menuSubtitleDirty = false
            return true
        else if key = "OK"
            chosen = m.menuSubItems[m.menuSubCursor]
            subMode = m.menuSubMode
            ApplySubItemChoice(subMode, chosen)
            if subMode <> "subcfg" and not trackPanel
                m.menuSubMode = ""
            end if
            RenderPlayerMenu()
            return true
        end if
        return true
    end if

    curRow = m.menuRows[m.menuCursor]
    if key = "back"
        ClosePlayerMenu()
        return true
    else if key = "up"
        m.menuCursor = (m.menuCursor - 1 + m.menuRows.Count()) mod m.menuRows.Count()
        RenderPlayerMenu()
        return true
    else if key = "down"
        m.menuCursor = (m.menuCursor + 1) mod m.menuRows.Count()
        RenderPlayerMenu()
        return true
    else if key = "left"
        QuickCycleRow(curRow.id, -1)
        RenderPlayerMenu()
        return true
    else if key = "right"
        QuickCycleRow(curRow.id, 1)
        RenderPlayerMenu()
        return true
    else if key = "OK"
        if curRow.id = "playpause"
            pending = m.osdMode = "vod" and m.vodIgnoreTerminal = true and m.vodSourceInstalled = false
            TogglePlaybackPause(m.video, m.osdMode, pending, false)
            RenderPlayerMenu()
        else if curRow.id = "previousEpisode" or curRow.id = "nextEpisode" or curRow.id = "episodeList"
            ClosePlayerMenu()
            m.top.episodeAction = curRow.episode
        else if curRow.id = "guide"
            ClosePlayerMenu()
            m.top.menuAction = "openGuide"
        else if curRow.id = "fav"
            m.top.menuAction = "toggleFav"
        else if curRow.id = "exit"
            ClosePlayerMenu()
            m.top.menuAction = "exitPlayer"
        else if curRow.hasSub = true
            m.menuSubMode = curRow.id
            m.menuSubItems = GetSubListForMode(m.menuSubMode)
            m.menuSubCursor = 0
            for i = 0 to m.menuSubItems.Count() - 1
                if m.menuSubItems[i].active = true then m.menuSubCursor = i : exit for
            end for
            RenderPlayerMenu()
        end if
        return true
    end if
    return true
end function

sub RenderPlayerMenu()
    if m.playerMenu = invalid then return
    m.playerMenu.RemoveChildren(m.playerMenu.GetChildren(-1, 0))
    if not m.menuOpen
        m.playerMenu.visible = false
        return
    end if
    m.playerMenu.visible = true
    m.menuRows = BuildPlayerMenuRows()
    if m.menuSubMode = "quality"
        for each row in m.menuRows
            if row.id = "quality" and row.hasSub <> true then m.menuSubMode = "" : exit for
        end for
    end if

    scrim = m.playerMenu.CreateChild("Rectangle")
    scrim.translation = [0,450]
    scrim.width = 1920 : scrim.height = 340
    ' Una superficie integrada con el reproductor, sin tarjetas flotantes.
    scrim.color = "0x101F38F2"

    hasSub = (m.menuSubMode <> "")
    if m.menuSubMode <> "audio"
        m.menuAudioKey = ""
        m.menuAudioDirty = false
    end if
    if m.menuSubMode <> "subs"
        m.menuSubtitleKey = ""
        m.menuSubtitleDirty = false
    end if
    if m.osdMode = "vod" and (m.menuSubMode = "audio" or m.menuSubMode = "subs")
        RenderTrackPanel()
        return
    end if
    MAIN_W = 810
    SUB_W  = 590
    GAP_X  = 24
    TOTAL_W = Tern(hasSub, MAIN_W + GAP_X + SUB_W, MAIN_W)
    PANEL_X = Int((1920 - TOTAL_W) / 2)
    ROW_H = 50
    ROW_STEP = 56
    mainVisible = m.menuRows.Count()
    if mainVisible > 3 then mainVisible = 3
    firstMain = m.menuCursor - Int(mainVisible / 2)
    if firstMain < 0 then firstMain = 0
    maxFirstMain = m.menuRows.Count() - mainVisible
    if firstMain > maxFirstMain then firstMain = maxFirstMain
    lastMain = firstMain + mainVisible - 1
    PANEL_H = 330
    PANEL_Y = 450
    ' Banda inferior fija; deja video superior y subtítulos desde y=790.
    accent = m.playerMenu.CreateChild("Rectangle")
    accent.translation = [PANEL_X + 18, PANEL_Y + 12] : accent.width = 5 : accent.height = 65 : accent.color = THEME_ACCENT()

    hdrTitle = m.playerMenu.CreateChild("Label")
    hdrTitle.translation = [PANEL_X + 36, PANEL_Y + 10]
    hdrTitle.width = MAIN_W - 72 : hdrTitle.height = 38
    hdrTitle.text = "MENÚ DE REPRODUCCIÓN"
    episode = m.top.episodeNavigation
    if m.osdMode = "vod" and Type(episode) = "roAssociativeArray" and episode.contentId = m.top.vodContentId and episode.seriesId = m.top.vodSeriesContentId
        if episode.resumeState = "loading" then hdrTitle.text = "MENÚ · Buscando episodios"
        if episode.resumeState = "unavailable" then hdrTitle.text = "MENÚ · Episodios no disponibles"
        if episode.resumeState = "no-next" then hdrTitle.text = "MENÚ · Sin episodio siguiente"
    end if
    hdrTitle.font = FormatMenuText("", 26, true)
    hdrTitle.color = THEME_ACCENT_LT()

    hdrSub = m.playerMenu.CreateChild("Label")
    hdrSub.translation = [PANEL_X + 36, PANEL_Y + 48]
    hdrSub.width = MAIN_W - 72 : hdrSub.height = 32
    hdrSub.text = SafeStr(m.top.channelName)
    hdrSub.font = FormatMenuText("", 21, false)
    hdrSub.color = THEME_MUTED()
    hdrSub.ellipsisText = "..."

    for i = firstMain to lastMain
        r = m.menuRows[i]
        ry = PANEL_Y + 94 + (i - firstMain) * ROW_STEP
        foc = (i = m.menuCursor)
        rbg = m.playerMenu.CreateChild("Rectangle")
        rbg.translation = [PANEL_X + 26, ry]
        rbg.width = MAIN_W - 52 : rbg.height = ROW_H
        rbg.color = Tern(foc, Tern(hasSub, "0x174D76EA", "0x174D76FF"), "0x101F38D8")
        if foc and not hasSub
            rRing = m.playerMenu.CreateChild("FocusFrame")
            rRing.translation = [PANEL_X + 22, ry - 4]
            rRing.frameWidth = MAIN_W - 44 : rRing.frameHeight = ROW_H + 8
        end if

        if foc
            rbar = m.playerMenu.CreateChild("Rectangle")
            rbar.translation = [PANEL_X + 34, ry + 14] : rbar.width = 4 : rbar.height = ROW_H - 28 : rbar.color = "0x39BBFFFF"
        end if

        rlbl = m.playerMenu.CreateChild("Label")
        rlbl.translation = [PANEL_X + 48, ry]
        rlbl.width = 320 : rlbl.height = ROW_H : rlbl.vertAlign = "center"
        rlbl.text = r.label
        rlbl.font = FormatMenuText("", 22, true)
        rlbl.color = "0xFFFFFFFF"

        valTxt = SafeStr(r.val)
        if r.hasSub = true then valTxt = valTxt + "  >"
        rval = m.playerMenu.CreateChild("Label")
        rval.translation = [PANEL_X + 372, ry]
        rval.width = MAIN_W - 418 : rval.height = ROW_H
        rval.vertAlign = "center" : rval.horizAlign = "right" : rval.ellipsisText = "..."
        rval.text = valTxt
        rval.font = FormatMenuText("", 20, foc)
        rval.color = Tern(foc, "0xFFFFFFFF", THEME_ACCENT_LT())
    end for

    hint = m.playerMenu.CreateChild("Label")
    hint.translation = [PANEL_X + 34, PANEL_Y + PANEL_H - 44]
    hint.width = MAIN_W - 68 : hint.height = 28
    hint.text = Tern(hasSub, "Arriba/Abajo Elegir   ·   OK Aplicar   ·   Atrás Volver", "Arriba/Abajo Elegir   ·   Izquierda/Derecha Cambiar   ·   OK Lista   ·   Atrás Cerrar")
    hint.font = FormatMenuText("", 18, false)
    hint.color = THEME_MUTED()

    if hasSub
        m.menuSubItems = GetSubListForMode(m.menuSubMode)
        if m.menuSubMode = "audio"
            currentKey = AudioMenuKey(m.menuSubItems)
            if m.menuAudioKey <> "" and m.menuAudioKey <> currentKey then m.menuAudioDirty = true
            m.menuAudioKey = currentKey
        end if
        if m.menuSubMode = "subs"
            RememberSubtitleMenu()
        end if
        SUB_X = PANEL_X + MAIN_W + GAP_X
        VISIBLE_SUB = 3
        if m.menuSubCursor >= m.menuSubItems.Count() then m.menuSubCursor = m.menuSubItems.Count() - 1
        if m.menuSubCursor < 0 then m.menuSubCursor = 0
        startS = m.menuSubCursor - Int(VISIBLE_SUB / 2)
        if startS < 0 then startS = 0
        maxS = m.menuSubItems.Count() - VISIBLE_SUB
        if maxS < 0 then maxS = 0
        if startS > maxS then startS = maxS
        lastS = startS + VISIBLE_SUB - 1
        if lastS >= m.menuSubItems.Count() then lastS = m.menuSubItems.Count() - 1

        spanH = PANEL_H

        divider = m.playerMenu.CreateChild("Rectangle")
        divider.translation = [SUB_X - Int(GAP_X / 2), PANEL_Y + 26]
        divider.width = 2 : divider.height = spanH - 52
        divider.color = "0x39BBFF66"
        sacc = m.playerMenu.CreateChild("Rectangle")
        sacc.translation = [SUB_X + 16, PANEL_Y + 34] : sacc.width = 4 : sacc.height = 40 : sacc.color = THEME_ACCENT_LT()

        subTitleMap = {
            audio: "AUDIO",
            subs: "SUBTÍTULOS",
            subcfg: "TAMAÑO Y SINCRONIZACIÓN",
            screen: "FORMATO DE PANTALLA",
            quality: "CALIDAD DE VIDEO"
        }
        sTitle = m.playerMenu.CreateChild("Label")
        sTitle.translation = [SUB_X + 32, PANEL_Y + 34]
        sTitle.width = SUB_W - 64 : sTitle.height = 40
        sTitle.text = SafeStr(subTitleMap[m.menuSubMode])
        sTitle.font = FormatMenuText("", 24, true)
        sTitle.color = THEME_ACCENT_LT()

        for j = startS to lastS
            si = m.menuSubItems[j]
            sy = PANEL_Y + 94 + (j - startS) * ROW_STEP
            sfoc = (j = m.menuSubCursor)
            sact = (si.active = true and si.pending <> true)
            sbg = m.playerMenu.CreateChild("Rectangle")
            sbg.translation = [SUB_X + 24, sy]
            sbg.width = SUB_W - 48 : sbg.height = ROW_H
            sbg.color = Tern(sfoc, "0x174D76FF", "0x101F38D8")
            if sfoc
                srRing = m.playerMenu.CreateChild("FocusFrame")
                srRing.translation = [SUB_X + 20, sy - 4]
                srRing.frameWidth = SUB_W - 40 : srRing.frameHeight = ROW_H + 8
            end if

            prefix = Tern(sact, "Activa: ", "")
            slbl = m.playerMenu.CreateChild("Label")
            slbl.translation = [SUB_X + 40, sy]
            slbl.width = SUB_W - 80 : slbl.height = ROW_H
            slbl.vertAlign = "center" : slbl.ellipsisText = "..."
            slbl.text = prefix + SafeStr(si.label)
            slbl.font = FormatMenuText("", 21, sfoc or sact)
            slbl.color = Tern(sfoc, "0xFFFFFFFF", Tern(sact, THEME_ACCENT_LT(), "0xE2E8F0FF"))
        end for
    end if
end sub

' Ambas columnas proyectan inventarios reales; sólo una recibe el control.
sub RenderTrackPanel()
    m.menuSubItems = GetSubListForMode(m.menuSubMode)
    if m.menuSubMode = "audio"
        currentKey = AudioMenuKey(m.menuSubItems)
        if m.menuAudioKey <> "" and m.menuAudioKey <> currentKey then m.menuAudioDirty = true
        m.menuAudioKey = currentKey
    else
        RememberSubtitleMenu()
    end if

    if m.menuSubCursor >= m.menuSubItems.Count() then m.menuSubCursor = m.menuSubItems.Count() - 1
    if m.menuSubCursor < 0 then m.menuSubCursor = 0
    if m.menuSubMode = "audio"
        audioRows = m.menuSubItems
        captionRows = GetSubListForMode("subs")
    else
        audioRows = GetSubListForMode("audio")
        captionRows = m.menuSubItems
    end if
    panelHeight = 330
    panelY = 450
    divider = m.playerMenu.CreateChild("Rectangle")
    divider.translation = [960, panelY + 30]
    divider.width = 2 : divider.height = panelHeight - 60
    divider.color = "0x39BBFF66"
    for each mode in ["audio", "subs"]
        columnX = 185
        title = "AUDIO"
        if mode = "subs"
            columnX = 975
            title = "SUBTÍTULOS"
        end if
        activeColumn = m.menuSubMode = mode
        items = audioRows
        if mode = "subs" then items = captionRows
        accent = m.playerMenu.CreateChild("Rectangle")
        accent.translation = [columnX + 24, panelY + 30]
        accent.width = 5 : accent.height = 40
        accent.color = Tern(activeColumn, THEME_ACCENT(), THEME_MUTED())
        header = m.playerMenu.CreateChild("Label")
        header.translation = [columnX + 43, panelY + 30]
        header.width = 690 : header.height = 40
        header.font = FormatMenuText("", 28, true)
        header.color = THEME_ACCENT_LT()
        header.text = title

        cursor = 0
        if activeColumn
            cursor = m.menuSubCursor
        else
            for i = 0 to items.Count() - 1
                if items[i].active = true then cursor = i : exit for
            end for
        end if
        first = cursor - 1
        if first < 0 then first = 0
        maxFirst = items.Count() - 3
        if maxFirst < 0 then maxFirst = 0
        if first > maxFirst then first = maxFirst
        last = first + 2
        if last >= items.Count() then last = items.Count() - 1
        for j = first to last
            item = items[j]
            y = panelY + 70 + (j - first) * 68
            focused = activeColumn and j = cursor
            bg = m.playerMenu.CreateChild("Rectangle")
            bg.translation = [columnX + 24, y]
            bg.width = 712 : bg.height = 60
            bg.color = Tern(focused, "0x174D76FF", "0x081321FF")
            if focused
                trackFrame = m.playerMenu.CreateChild("FocusFrame")
                trackFrame.translation = [columnX + 20, y - 4]
                trackFrame.frameWidth = 720 : trackFrame.frameHeight = 68
            end if
            badge = ""
            if item.pending = true or item.kind = "pending"
                badge = "CARGANDO"
            else if item.kind = "unavailable"
                badge = "NO DISP."
            else if item.active = true
                if item.kind = "native" then badge = "ACTIVA"
                if item.kind = "srt" or item.kind = "tsidx" then badge = "ELEGIDA"
                if item.kind = "off"
                    if item.offConfirmed = true
                        badge = "APAGADOS"
                    else if item.offRequested = true
                        badge = "SOLICITADO"
                    end if
                end if
            end if

            label = m.playerMenu.CreateChild("Label")
            label.translation = [columnX + 45, y]
            label.width = Tern(badge <> "", 470, 670)
            label.height = 60
            label.font = FormatMenuText("", 23, focused)
            label.vertAlign = "center" : label.ellipsisText = "..."
            label.color = Tern(focused, "0xFFFFFFFF", "0xE2E8F0FF")
            label.text = SafeStr(item.label)

            ' La evidencia no comparte el espacio del idioma ni el foco.
            if badge <> ""
                badgeBg = m.playerMenu.CreateChild("Rectangle")
                badgeBg.translation = [columnX + 540, y + 8]
                badgeBg.width = 172 : badgeBg.height = 44
                badgeBg.color = Tern(focused, "0x101F38FF", "0x174D76FF")
                badgeLabel = m.playerMenu.CreateChild("Label")
                badgeLabel.translation = [columnX + 540, y]
                badgeLabel.width = 172 : badgeLabel.height = 60
                badgeLabel.horizAlign = "center" : badgeLabel.vertAlign = "center"
                badgeLabel.font = FormatMenuText("", 18, true)
                badgeLabel.color = THEME_ACCENT_LT()
                badgeLabel.text = badge
            end if
        end for
    end for
    hint = m.playerMenu.CreateChild("Label")
    hint.translation = [185, panelY + panelHeight - 55]
    hint.width = 1550 : hint.height = 45
    hint.font = FormatMenuText("", 21, false)
    hint.color = THEME_ACCENT_LT()
    hint.text = "Izquierda/Derecha Columna   ·   Arriba/Abajo Pista   ·   OK Aplicar   ·   Atrás Volver"
    hint.horizAlign = "center"
end sub
