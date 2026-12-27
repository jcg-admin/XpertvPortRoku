sub init()
    m.videoFrame  = m.top.FindNode("videoFrame")
    m.video       = m.top.FindNode("video")
    m.playerBg    = m.top.FindNode("playerBg")
    m.playerMenu  = m.top.FindNode("playerMenu")
    m.spinner     = m.top.FindNode("spinner")
    m.playbackStatus = m.top.FindNode("playbackStatus")
    m.osd         = m.top.FindNode("osd")
    m.liveOsd     = m.top.FindNode("liveOsd")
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
    m.vodPlayIcon    = m.top.FindNode("vodPlayIcon")
    m.vodPauseIcon   = m.top.FindNode("vodPauseIcon")
    m.vodElapsedLbl  = m.top.FindNode("vodElapsedLbl")
    m.vodTotalLbl    = m.top.FindNode("vodTotalLbl")
    m.uiPaused       = false
    m.avInfo      = m.top.FindNode("avInfo")
    m.subGroup    = m.top.FindNode("subGroup")
    m.subLabel    = m.top.FindNode("subLabel")
    m.subShadow   = m.top.FindNode("subShadow")
    m.vodSubs     = []
    m.subTracks   = []
    m.subCues     = []
    m.subCache    = {}
    m.subLangIdx  = -1        ' -1 = apagado
    m.subCueIdx   = 0         ' cursor: última cue mostrada
    m.subOffset   = 2.0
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
    m.vodWatchTimer = invalid
    m.vodWatchdogEnabled = true
    m.vodIgnoreTerminal = false
    m.vodSourceInstalled = false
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
    m.screenModeIdx = LoadPlayerPrefInt("screen_mode", 0, 0, 4)
    m.subSizeIdx    = LoadPlayerPrefInt("sub_size", 1, 0, 2)
    m.hardwareInfo = Hardware_Detect()
    m.video.ObserveField("state", "OnVideoState")
    m.video.ObserveField("position", "OnPosition")
    m.video.ObserveField("videoFormat", "OnVideoFormat")
    m.video.ObserveField("audioFormat", "OnAudioFormat")
    m.video.ObserveField("availableAudioTracks", "OnAvailableAudioTracks")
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
    m.liveOsdFavGroup = m.top.FindNode("liveOsdFavGroup")
    m.top.ObserveField("statusMessage", "OnStatusMessage")
    m.top.ObserveField("isFavorite", "OnFavoriteChanged")
    m.vodDuration = 0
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
sub OnStatusMessage(event as Object)
    msg = SafeStr(event.GetData())
    if msg <> SafeStr(m.top.statusMessage) then return
    m.liveStatusLabel.text = msg
    m.liveStatus.visible = (msg <> "" and m.top.displayMode = "fullscreen")
end sub
function OwnsVideoFormatEvent(event as Object, field as String) as Boolean
    if m.video = invalid or m.video.content = invalid then return false
    src = event.GetRoSGNode()
    if src = invalid then return false
    if not src.IsSameNode(m.video) then return false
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
sub OnDisplayMode(event as Object)
    mode = SafeStr(event.GetData())
    if mode <> SafeStr(m.top.displayMode) then return
    if mode = "embedded"
        ClosePlayerMenu()
        m.playerBg.translation = [340, 146]
        m.playerBg.width = 1044
        m.playerBg.height = 588
        if m.videoFrame <> invalid then m.videoFrame.clippingRect = [340, 146, 1044, 588]
        m.video.translation = [340, 146]
        m.video.width = 1044
        m.video.height = 588
        m.osd.visible = false
        m.liveOsd.visible = false
        m.liveStatus.visible = false
        m.spinner.translation = [832, 410]
        if m.playbackStatus <> invalid then m.playbackStatus.translation = [622, 510]
    else
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 1920
        m.playerBg.height = 1080
        if m.videoFrame <> invalid then m.videoFrame.clippingRect = [0, 0, 1920, 1080]
        ApplyScreenFormat()
        m.liveStatus.visible = (SafeStr(m.top.statusMessage) <> "")
        m.spinner.translation = [920, 490]
        if m.playbackStatus <> invalid then m.playbackStatus.translation = [720, 590]
    end if
end sub
sub OnTransport(event as Object)
    cmd = event.GetData()
    if cmd = "cyclesub"
        CycleSub()
    else if cmd = "playpause"
        if m.video = invalid or m.video.content = invalid then return
        state = m.video.state
        if state = "error" or state = "stopped" or state = "stopping" or state = "finished" or state = "closed" then return
        if state = "paused"
            m.uiPaused = false
            m.video.control = "resume"
            FlashAV("Reproduciendo")
        else
            m.uiPaused = true
            m.video.control = "pause"
            FlashAV("Pausa")
        end if
    else if cmd = "seekfwd" or cmd = "seekback"
        if m.osdMode <> "vod" or m.video = invalid or m.video.content = invalid then return
        if cmd = "seekfwd" then SeekBy(15) else SeekBy(-15)
    else if cmd = "sublater"
        NudgeSub(0.5)
    else if cmd = "subearlier"
        NudgeSub(-0.5)
    end if
    if not m.menuOpen then ShowOSD()
end sub
sub NudgeSub(delta as Float)
    m.subOffset = m.subOffset + delta
    RenderSubAt(SubtitlePosition())
    sign = "+"
    if m.subOffset < 0 then sign = ""
    FlashAV("Sub sync: " + sign + Str(m.subOffset).Trim() + "s")
end sub
sub SeekBy(secs as Integer)
    posn = m.video.position
    if posn = invalid then posn = 0
    target = posn + secs
    if target < 0 then target = 0
    SyncVodDurationFromVideo()
    if m.vodDuration > 0
        lastSafePosition = m.vodDuration - 2
        if lastSafePosition < 0 then lastSafePosition = 0
        ' Un avance al final no debe devolver la reproducción hacia atrás.
        if secs > 0 and lastSafePosition > 0 and posn >= lastSafePosition then return
        if target > lastSafePosition then target = lastSafePosition
    end if
    m.video.seek = target
    UpdateVodProgress(target)
    FlashAV(Tern(secs > 0, "Avance +", "Retroceso -") + Abs(secs).ToStr() + "s")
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
        print "[XuperCover] start uri="; SafeStr(urls[0]); " count="; urls.Count()
        m.vodCoverPoster.uri = SafeStr(urls[0])
    else
        m.vodCoverUrls = []
        m.vodCoverIdx = 0
        print "[XuperCover] empty urls fallback="; SafeStr(m.top.channelLogo)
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
    if contentId = "" then return
    RetireProxyForVod()
    ClosePlayerMenu()
    ResetSubContent()
    m.vodGen = m.vodGen + 1
    RetireVodSelection()
    m.vodVariants = []
    m.vodVariantIdx = 0
    SetVodPlaybackState("PLAYBACK_LOADING")
    ClearPlaybackError()
    m.acceptLiveVideoEvents = false
    if m.video <> invalid
        m.video.control = "stop"
        m.video.content = invalid
    end if
    m.osdMode = "vod"
    m.pendingVodSeek = 0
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
        m.progressKnob.translation = [420, 935]
        m.progressKnob.visible = false
    end if
    if m.progressKnobHalo <> invalid
        m.progressKnobHalo.translation = [416, 931]
        m.progressKnobHalo.visible = false
    end if
    if m.vodElapsedLbl <> invalid then m.vodElapsedLbl.text = "0:00"
    if m.vodTotalLbl <> invalid then m.vodTotalLbl.text = "--:--"
    m.uiPaused = false
    backHint = m.top.FindNode("backHint")
    if backHint <> invalid then backHint.text = "OK Menú   ·   « Retroceder  ·  Adelantar »   ·   Play/Pausa   ·   Atrás Salir"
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
    cachedSlb = GetCachedSlb()
    if cachedSlb <> invalid
        m.slbDataVod = cachedSlb
    else
        slb = Api_OpTask("slbInfo", {})
        if slb = invalid
            SetPlaybackUiState("error")
            m.top.state = "error"
            return
        end if
        slb.generation = m.vodGen
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        m.slbTask = slb
        m.slbTask.ObserveField("rawResp", "OnVodSlbResp")
        m.slbTask.ObserveField("error",   "OnVodStreamError")
        m.slbTask.control = "RUN"
    end if
    lic = Api_OpTask(op, args)
    if lic = invalid
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    lic.generation = m.vodGen
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnVodLicResp")
    m.licTask.ObserveField("error",   "OnVodStreamError")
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
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    data = Api_ParseOp(event.GetData())
    if data = invalid or data.cdn_list = invalid
        m.slbCacheData = invalid
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    SaveCachedSlb(data)
    m.slbDataVod = data
    TryStartVod()
end sub
sub OnVodLicResp(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    lic = ExtractVodLicense(Api_ParseOp(event.GetData()))
    if lic = invalid
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    m.vodVariants  = lic.variants
    m.vodLicense   = lic.variants
    m.vodSubs      = lic.subs        ' [{lang, url}] subtítulos .srt externos
    m.vodDuration  = lic.duration
    TryStartVod()
end sub
function ExtractVodLicense(data as Object) as Dynamic
    if data = invalid or data.episodeList = invalid or data.episodeList.Count() = 0 then return invalid
    ep = data.episodeList[0]
    if ep.totalMovieList = invalid or ep.totalMovieList.Count() = 0 then return invalid
    subs = []
    if ep.subtitleList <> invalid
        for each s in ep.subtitleList
            if s <> invalid and s.file <> invalid and s.file.Count() > 0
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
        if tm.movieList <> invalid
            for each mv in tm.movieList
                mediaCode = SafeStr(mv.contentId)
                license = ""
                if mv.licenseList <> invalid and mv.licenseList.Count() > 0
                    license = SafeStr(mv.licenseList[0].license)
                end if
                if mediaCode <> "" and license <> "" and seen[mediaCode] = invalid
                    seen[mediaCode] = true
                    codec = Hardware_CodecFromMetadata(mv)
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
    if src = invalid then return 0.0
    for each k in keys
        s = SafeStr(src[k]).Trim()
        if s <> ""
            n = Val(s)
            if n > 0 then return n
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
    h = Int(VodTrackNumber(mv, ["videoHeight", "height", "pixelHeight"]))
    if h > 0 then return h
    h = Int(VodTrackNumber(tm, ["videoHeight", "height", "pixelHeight"]))
    if h > 0 then return h
    qualityText = LCase(qText)
    if Instr(1, qualityText, "2160") > 0 or Instr(1, qualityText, "4k") > 0 or Instr(1, qualityText, "uhd") > 0 then return 2160
    if Instr(1, qualityText, "1440") > 0 then return 1440
    if Instr(1, qualityText, "1080") > 0 or Instr(1, qualityText, "fhd") > 0 then return 1080
    if Instr(1, qualityText, "720") > 0 or Instr(1, qualityText, "hd") > 0 then return 720
    if Instr(1, qualityText, "480") > 0 or Instr(1, qualityText, "sd") > 0 then return 480
    if Instr(1, qualityText, "360") > 0 then return 360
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
    rawEnc = SafeStr(v.rawEncode)
    supported = Hardware_CodecSupported(hw, codecName)
    hevcOk = (hw <> invalid and hw.hevc = true)
    bridgeReady = (ReadVideoBridgeHost() <> "")
    if supported = false
        if (Instr(1, codecName, "HEVC") > 0 or Instr(1, codecName, "H.265") > 0) and bridgeReady
            score = score + 300
        else
            score = score + 20000
        end if
    else if Instr(1, codecName, "H.264") > 0 or Instr(1, codecName, "AVC") > 0
        score = score + 0
    else if Instr(1, codecName, "HEVC") > 0 or Instr(1, codecName, "H.265") > 0
        if hevcOk
            score = score + 80
        else if bridgeReady
            score = score + 300
        else
            score = score + 20000
        end if
    else
        score = score + 160
    end if
    if Instr(1, rawEnc, "av1") > 0 or Instr(1, rawEnc, "vp9") > 0 or Instr(1, rawEnc, "10bit") > 0 or Instr(1, rawEnc, "hdr") > 0
        score = score + 500
    end if
    score = score + VodAudioPenalty(SafeStr(v.audioInfo))
    h = 0
    if v.height <> invalid then h = v.height
    if hevcOk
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
    k = v4a21()
    if k = invalid
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    cdns = VodCollectCdns(m.slbDataVod)
    if cdns.Count() = 0
        m.slbCacheData = invalid
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    playable = []
    bridgeHost = ReadVideoBridgeHost()
    skipIncompatibleHevc = false
    if bridgeHost = "" and m.hardwareInfo <> invalid
        ' Sin capacidad comprobada no se cambia el comportamiento indeterminado.
        skipIncompatibleHevc = (m.hardwareInfo.hevc = false)
    end if
    rejectedHevc = false
    for each variant in m.vodVariants
        codec = UCase(SafeStr(variant.codec))
        if skipIncompatibleHevc and (Instr(1, codec, "HEVC") > 0 or Instr(1, codec, "H.265") > 0)
            rejectedHevc = true
        else
            exts = [{ ext: "ts", pen: 150 }]
            if SafeStr(variant.videoFormat) = "mp4"
                exts = [{ ext: "mp4", pen: 0 }, { ext: "ts", pen: 500 }]
            end if
            for each spec in exts
                urls = []
                urlHeaders = []
                format = ""
                for each proto in ["http://", "https://"]
                    for each cdn in cdns
                        baseTpl = SafeStr(k.vodUrl)
                        if proto = "https://" then baseTpl = baseTpl.Replace("http://", "https://")
                        if spec.ext = "mp4" then baseTpl = baseTpl.Replace("_media.ts", "_media.mp4")
                        url = v4a28(baseTpl, { host: cdn.host, code: variant.mediaCode })
                        if format = "" then format = StreamFormatForUrl(url)
                        urls.Push(url)
                        urlHeaders.Push(StreamHeaders(k, cdn.auth, variant.license))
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
                    print "[XuperVOD] variant code="; variant.mediaCode; " codec="; variant.codec; " fmt="; format; " audio="; variant.audioInfo; " q="; variant.quality; " score="; score
                end if
            end for
        end if
    end for
    if playable.Count() = 0 and rejectedHevc
        m.vodVariants = []
        m.bestBridgeVariant = invalid
        m.playingVod = false
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
    if playable.Count() = 0
        print "[XuperVOD] No playable variants found"
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    ' Ordenar ascendente por score (menor = mas compatible y mejor pista)
    n = playable.Count()
    for i = 0 to n - 2
        for j = i + 1 to n - 1
            if playable[j].score < playable[i].score
                tmp = playable[i]
                playable[i] = playable[j]
                playable[j] = tmp
            end if
        end for
    end for
    m.vodVariants = playable
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.bestBridgeVariant = playable[0]
    hevcOk = (m.hardwareInfo <> invalid and m.hardwareInfo.hevc = true)
    bestSupported = Hardware_CodecSupported(m.hardwareInfo, SafeStr(playable[0].codec))
    if not hevcOk and bestSupported <> invalid and (playable[0].score >= 20000 or bestSupported = false) and bridgeHost <> ""
        print "[XuperBridge] Sin pista H.264 nativa; usando integración opcional"
        TryStartVodViaBridge(playable[0])
        return
    end if
    PlayVodUrl()
end sub
sub RetireVodSelection()
    RetireVodWatchdog()
    StopVodDurTask()
    StopTsProxy()
    m.tsSelectable = false
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.vodDirectUrl = ""
    m.vodDirectHeaders = invalid
    if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = invalid
    if m.probeTask <> invalid then m.probeTask.control = "STOP"
    m.probeTask = invalid
    if m.bridgeTask <> invalid then m.bridgeTask.control = "STOP"
    m.bridgeTask = invalid
    if SafeStr(m.bridgeSid) <> "" then StopPcBridge()
    m.playingBridge = false
    m.bridgeUsed = false
end sub
sub TryStartVodViaBridge(variant as Object)
    RetireVodSelection()
    host = ReadVideoBridgeHost()
    t = invalid
    if host <> "" and variant <> invalid then t = CreateVideoBridgeTask()
    if t = invalid
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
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
    t.ObserveField("result", "OnBridgeSessionResult")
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
    if host = "" then host = ReadVideoBridgeHost()
    if host = "" then return
    t = CreateVideoBridgeTask()
    if t = invalid then return
    t.action = "stop"
    t.bridgeHost = host
    if sid <> "" then t.payload = { sid: sid }
    m.bridgeStopTask = t
    t.control = "RUN"
end sub
function StreamFormatForUrl(url as String) as String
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
        if pathStart = 0 then return "hls"
        path = Mid(path, pathStart)
    end if
    if Right(path, 5) = ".m3u8" then return "hls"
    if Right(path, 4) = ".mpd" then return "dash"
    if Right(path, 4) = ".mp4" or Right(path, 4) = ".m4v" then return "mp4"
    if Right(path, 4) = ".mkv" then return "mkv"
    if Right(path, 3) = ".ts" then return "ts"
    if Right(path, 4) = ".ism" then return "smooth"
    return "hls"
end function
sub PlayVodUrl()
    if m.vodVariants = invalid or m.vodVariantIdx < 0 or m.vodVariantIdx >= m.vodVariants.Count()
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    variant = m.vodVariants[m.vodVariantIdx]
    m.vodUrls = variant.urls
    m.vodUrlHeaders = variant.urlHeaders
    m.vodHeaders = variant.headers
    m.vodDuration = variant.duration
    if SafeStr(variant.codec) <> "" then m.top.detectedVideoCodec = SafeStr(variant.codec)
    if m.probeTask <> invalid then m.probeTask.control = "STOP"
    m.vodProbeAttempt = m.vodProbeAttempt + 1
    m.probeTask = createObject("roSGNode", "VodProbeTask")
    m.probeTask.generation = m.vodGen
    m.probeTask.attempt = m.vodProbeAttempt
    m.probeTask.ObserveField("okUrl", "OnVodHostPicked")
    m.probeTask.urls       = m.vodUrls
    m.probeTask.headers    = m.vodHeaders
    m.probeTask.headerList = m.vodUrlHeaders
    m.probeTask.control = "RUN"
end sub
sub OnVodHostPicked(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.probeTask = invalid then return
    if not src.isSameNode(m.probeTask) then return
    if src.generation <> m.vodGen or src.attempt <> m.vodProbeAttempt then return
    m.probeTask = invalid
    url = SafeStr(event.GetData())
    if url = ""
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    m.vodUrlIdx = 0
    for i = 0 to m.vodUrls.Count() - 1
        if m.vodUrls[i] = url then m.vodUrlIdx = i
    end for
    h = ResolveVodRouteContext(m.vodUrlIdx, m.vodUrlHeaders, m.vodHeaders)
    SetPlaybackUiState("none")
    m.playingVod = true
    LaunchVodStream(url, h, m.vodVariants[m.vodVariantIdx].format)
end sub
sub PlayVodUrlAt(idx as Integer)
    if m.vodUrls = invalid or idx < 0 or idx >= m.vodUrls.Count()
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    h = ResolveVodRouteContext(idx, m.vodUrlHeaders, m.vodHeaders)
    m.playingVod = true
    LaunchVodStream(m.vodUrls[idx], h, m.vodVariants[m.vodVariantIdx].format)
end sub
sub LaunchVodStream(url as String, headers as Dynamic, fmt as String)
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
            else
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
sub StartVodDurTask(url as String, headers as Dynamic)
    StopVodDurTask()
    dt = CreateObject("roSGNode", "VodDurTask")
    if dt = invalid then return
    dt.generation = m.vodGen
    dt.url = url
    dt.headers = headers
    dt.ObserveField("duration", "OnVodDurDone")
    m.vodDurTask = dt
    dt.control = "RUN"
end sub
sub StopVodDurTask()
    if m.vodDurTask <> invalid
        m.vodDurTask.UnobserveField("duration")
        m.vodDurTask.cancelled = true
        m.vodDurTask.control = "STOP"
        m.vodDurTask = invalid
    end if
end sub
sub OnVodDurDone(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.vodDurTask = invalid then return
    if not src.isSameNode(m.vodDurTask) then return
    if src.generation <> m.vodGen then return
    dur = event.GetData()
    if dur <> invalid and dur > 60
        m.vodDuration = dur
        if m.osdMode = "vod"
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
        end if
    end if
end sub
sub StartTsAudioProxy(url as String, headers as Dynamic, audioInfo as String, targetIdx as Integer)
    StopTsProxy()
    t = CreateObject("roSGNode", "TsAudioProxy")
    if t = invalid
        PlayUrl(url, headers, false, "ts")
        return
    end if
    t.generation = m.vodGen
    t.srcUrl = url
    t.headers = headers
    t.audioInfo = audioInfo
    t.targetAudioIdx = targetIdx
    t.ObserveField("ready", "OnTsProxyReady")
    t.ObserveField("error", "OnTsProxyError")
    t.ObserveField("detectedTracksJson", "OnTsProxyTracks")
    m.tsProxyTask = t
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    t.control = "RUN"
end sub
sub StopTsProxy()
    if m.tsProxyTask <> invalid
        m.tsProxyTask.UnobserveField("ready")
        m.tsProxyTask.UnobserveField("error")
        m.tsProxyTask.UnobserveField("detectedTracksJson")
        m.tsProxyTask.stopReq = true
        m.tsProxyTask.control = "STOP"
        m.tsProxyTask = invalid
    end if
end sub
sub OnTsProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen or event.GetData() <> true then return
    pUrl = SafeStr(src.proxyUrl)
    if pUrl <> ""
        PlayUrl(pUrl, invalid, false, "ts")
    end if
end sub
sub OnTsProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    print "[XuperTsProxy] Fallback directo error="; SafeStr(event.GetData())
    StopTsProxy()
    m.tsActiveAudioIdx = 0
    m.vodTargetAudioIdx = -1
    m.tsAudioTracks = invalid
    m.manualAudioSet = false
    if SafeStr(m.vodDirectUrl) <> "" then PlayUrl(m.vodDirectUrl, m.vodDirectHeaders, false, "ts")
end sub
sub OnTsProxyTracks(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.tsProxyTask = invalid then return
    if not src.isSameNode(m.tsProxyTask) then return
    if src.generation <> m.vodGen then return
    raw = SafeStr(event.GetData())
    ' Una notificación anterior no debe mezclar inventario antiguo con
    ' el índice actual. Los campos de Task no son una transacción nativa.
    currentRaw = src.detectedTracksJson
    if currentRaw = invalid or raw <> currentRaw then return
    if raw = "" then return
    parsed = ParseJson(raw)
    if type(parsed) <> "roArray" then return
    selIdx = src.selectedAudioIdx
    if raw <> src.detectedTracksJson then return
    if selIdx = invalid then return
    if selIdx < -1 or selIdx >= parsed.Count() then return
    m.tsAudioTracks = parsed
    m.tsActiveAudioIdx = selIdx
    if m.menuOpen then RenderPlayerMenu()
end sub
function TryNextVodVariant(reason as String) as Boolean
    if m.vodVariants = invalid then return false
    nextIdx = FindNextDirectVodVariant(m.vodVariants, m.vodVariantIdx, m.hardwareInfo)
    if nextIdx >= 0
        RetireVodSelection()
        m.vodVariantIdx = nextIdx
        m.vodUrlIdx = 0
        m.vodIgnoreTerminal = true
        m.vodSourceInstalled = false
        m.playingVod = false
        SetVodPlaybackState("PLAYBACK_LOADING")
        SetPlaybackUiState("loading")
        m.vodFallbackTimer = CreateObject("roSGNode", "Timer")
        m.vodFallbackTimer.duration = 0.25
        m.vodFallbackTimer.repeat = false
        m.vodFallbackTimer.ObserveField("fire", "OnVodFallbackTimer")
        m.vodFallbackTimer.control = "start"
        return true
    end if
    if not m.bridgeUsed and m.bestBridgeVariant <> invalid and ReadVideoBridgeHost() <> ""
        print "[XuperBridge] Pistas directas fallaron ("; reason; "); intentando integración opcional"
        TryStartVodViaBridge(m.bestBridgeVariant)
        return true
    end if
    return false
end function
sub OnVodFallbackTimer(event as Object)
    if m.vodFallbackTimer = invalid then return
    if not m.vodFallbackTimer.isSameNode(event.GetRoSGNode()) then return
    m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = invalid
    PlayVodUrl()
end sub
function SingleLangName(code as String) as String
    c = LCase(code).Trim()
    if Instr(1, c, "latino") > 0 or Instr(1, c, "latam") > 0 or c = "419" then return "Español Latino"
    if Instr(1, c, "castellano") > 0 then return "Español (Cast.)"
    if c = "es" or c = "spa" or c = "esp" or Instr(1, c, "espa") > 0 or Instr(1, c, "spanish") > 0 then return "Español"
    if c = "en" or c = "eng" or Instr(1, c, "english") > 0 then return "English"
    if c = "pt" or c = "por" or Instr(1, c, "portug") > 0 or Instr(1, c, "brasil") > 0 then return "Português"
    if c = "fr" or c = "fra" or c = "fre" then return "Français"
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
    ClosePlayerMenu()
    ResetSubContent()
    m.pendingVodSeek = 0
    m.preserveSubsOnPlay = false
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.nativeSubTrack = ""
    m.liveGen = m.top.requestGeneration
    m.vodGen = m.vodGen + 1
    m.acceptLiveVideoEvents = false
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
    msg = LCase(SafeStr(m.video.errorMsg))
    if Instr(1, msg, "unsupported") > 0 then return true
    if Instr(1, msg, "format") > 0 then return true
    return false
end function
sub OnStreamError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    if m.licTask <> invalid and src.isSameNode(m.licTask) and RetryLiveLicenseFallback() then return
    SetPlaybackUiState("none")
    m.top.stateGeneration = m.liveGen
    SetPlaybackUiState("error")
    m.top.state = "error"
end sub
sub OnVodStreamError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    SetPlaybackUiState("none")
    m.playingVod = false
    SetPlaybackUiState("error")
    m.top.state = "error"
end sub
sub OnSlbResp(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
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
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    data = Api_ParseOp(event.GetData())
    if data = invalid or data.liveAddressList = invalid or data.liveAddressList.Count() = 0
        if RetryLiveLicenseFallback() then return
        m.top.stateGeneration = m.liveGen
        SetPlaybackUiState("error")
        m.top.state = "error"
        return
    end if
    chosen = invalid
    for each la in data.liveAddressList
        if la <> invalid and IsValidStr(SafeStr(la.playCode)) and IsValidStr(SafeStr(la.license))
            chosen = la
            exit for
        end if
    end for
    if chosen = invalid then chosen = data.liveAddressList[0]
    m.liveAddr = chosen
    TryStartPlayback()
end sub
sub TryStartPlayback()
    if m.slbData = invalid or m.liveAddr = invalid then return
    reqs = BuildStreamRequests(m.slbData, m.liveAddr)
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
sub StartLive(url as String, headers as Object, fbUrls = invalid as Dynamic, fbHeaders = invalid as Dynamic)
    m.lastDirectUrl = url
    m.streamHeaders = headers
    if m.proxyTask <> invalid then m.proxyTask.control = "STOP"
    m.proxyTask = createObject("roSGNode", "ManifestProxy")
    m.proxyTask.generation = m.liveGen
    m.proxyTask.ObserveField("ready", "OnProxyReady")
    m.proxyTask.ObserveField("error", "OnProxyError")
    m.proxyTask.srcUrl  = url
    m.proxyTask.headers = headers
    if fbUrls <> invalid then m.proxyTask.fallbackUrls = fbUrls
    if fbHeaders <> invalid then m.proxyTask.fallbackHeaders = fbHeaders
    m.proxyTask.control = "RUN"
end sub
sub OnProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if m.proxyTask = invalid then return
    if not src.isSameNode(m.proxyTask) then return
    if src.generation <> m.liveGen then return
    if event.GetData() <> true then return
    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"
    PlayUrl(url, m.streamHeaders)
end sub
sub OnProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if m.proxyTask = invalid then return
    if not src.isSameNode(m.proxyTask) then return
    if src.generation <> m.liveGen then return
    if m.lastDirectUrl <> invalid and m.lastDirectUrl <> ""
        m.proxyTask = invalid
        src.control = "STOP"
        PlayUrl(m.lastDirectUrl, m.streamHeaders)
    end if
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
sub RetireProxyForVod()
    proxyOwner = m.proxyTask
    m.proxyTask = invalid
    if proxyOwner <> invalid then proxyOwner.control = "STOP"
end sub
sub OnVodUrlSet(event as Object)
    url = event.GetData()
    if url = "" or url = invalid then return
    RetireProxyForVod()
    ClosePlayerMenu()
    m.vodGen = m.vodGen + 1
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
sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "hls" as String)
    RetireVodWatchdog()
    if m.video.state = "error" or m.video.state = "finished"
        m.video.control = "stop"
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
    print "[XuperPlay] isLive="; isLive; " fmt="; fmt; " codec="; m.top.detectedVideoCodec
    if isLive
        content.playStart = 0
        m.video.enableTrickPlay = false
    else
        m.video.enableTrickPlay = true
        m.video.notificationInterval = 0.1
        if m.vodDuration > 0 then content.length = m.vodDuration
    end if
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
    ' Cada fuente debe aportar sus propias observaciones de Video.
    m.top.detectedVideoFormat = ""
    m.top.detectedAudioFormat = ""
    m.video.content = content
    if not isLive then m.vodSourceInstalled = true
    SetPlaybackUiState("loading")
    m.video.control = "play"
    if not isLive then ArmVodWatchdog("startup")
    if not m.menuOpen then ShowOSD()
end sub
sub CycleSub()
    n = 0
    if m.vodSubs <> invalid then n = m.vodSubs.Count()
    if n = 0
        FlashAV("Sin subtítulos")
        return
    end if
    m.subLangIdx = m.subLangIdx + 1
    if m.subLangIdx >= n
        m.subLangIdx = -1
        SubOff()
        FlashAV("Subtítulos: Off")
    else
        sub_ = m.vodSubs[m.subLangIdx]
        lang = SafeStr(sub_.lang)
        FlashAV("Subtítulos: " + LangName(lang))
        LoadSub(SafeStr(sub_.url))
    end if
end sub
sub ResetSubContent()
    SubOff()
    m.subLangIdx = -1
    m.subCache = {}
    m.vodSubs = []
end sub
sub SubOff()
    if m.srtTask <> invalid
        m.srtTask.UnobserveField("cues")
        m.srtTask.control = "STOP"
        m.srtTask = invalid
    end if
    m.subCues = []
    m.subCueIdx = 0
    m.subLabel.text = ""
    m.subShadow.text = ""
    m.subGroup.visible = false
end sub
sub LoadSub(url as String)
    SubOff()
    if url = "" then return
    cached = m.subCache[url]
    if cached <> invalid
        m.subCues = cached
        m.subGroup.visible = true
        RenderSubAt(SubtitlePosition())
        return
    end if
    m.srtTask = CreateObject("roSGNode", "SubtitleTask")
    m.srtTask.ObserveField("cues", "OnSrtParsed")
    m.srtTask.url = url
    m.srtTask.control = "RUN"
end sub
sub OnSrtParsed(event as Object)
    if m.srtTask = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.isSameNode(m.srtTask) then return
    src.UnobserveField("cues")
    m.srtTask = invalid
    cues = event.GetData()
    if cues = invalid then cues = []
    if cues.Count() > 0 then m.subCache[src.url] = cues
    m.subCues = cues
    m.subCueIdx = 0
    if cues.Count() = 0
        FlashAV("Subtítulo vacío")
        m.subGroup.visible = false
        return
    end if
    m.subGroup.visible = true
    RenderSubAt(SubtitlePosition())
end sub
function CurPos() as Integer
    p = m.video.position
    if p = invalid then return 0
    return p
end function
function SubtitlePosition() as Dynamic
    position = m.video.position
    if position = invalid then return 0
    return position
end function
sub RenderSubAt(posn as Dynamic)
    if m.subLangIdx < 0 or m.subCues.Count() = 0 then return
    look = posn - m.subOffset
    if m.subCueIdx >= m.subCues.Count() then m.subCueIdx = 0
    if m.subCues[m.subCueIdx].s > look then m.subCueIdx = 0
    txt = ""
    i = m.subCueIdx
    while i < m.subCues.Count()
        c = m.subCues[i]
        if look < c.s
            exit while
        else if look <= c.e
            txt = c.t
            m.subCueIdx = i
            exit while
        end if
        i = i + 1
    end while
    if m.subLabel.text <> txt
        m.subLabel.text = txt
        m.subShadow.text = txt
    end if
end sub
sub FlashAV(msg as String)
    m.avInfo.text = msg
    m.avInfo.visible = true
    ShowOSD()
    m.avTimer = CreateObject("roSGNode", "Timer")
    m.avTimer.duration = 3
    m.avTimer.repeat = false
    m.avTimer.ObserveField("fire", "HideAV")
    m.avTimer.control = "start"
end sub
sub HideAV(event as Object)
    m.avInfo.visible = false
end sub
sub ShowOSD()
    if m.top.displayMode = "embedded"
        m.osd.visible = false
        m.liveOsd.visible = false
        return
    end if
    if m.osdMode = "live"
        m.osd.visible = false
        m.liveOsd.visible = true
    else
        m.liveOsd.visible = false
        UpdateClock(invalid)
        UpdateVodOsdMeta()
        UpdateVodProgress(CurPos())
        m.osd.visible = true
        vdLog = 0
        if m.video <> invalid and m.video.duration <> invalid then vdLog = m.video.duration
        print "[XuperOSD] pos="; CurPos(); " vodDur="; m.vodDuration; " videoDur="; vdLog; " cover="; SafeStr(m.vodCoverPoster.uri)
    end if
    RetireOsdTimer()
    if m.osdMode = "vod" and m.video <> invalid and m.video.state = "paused"
        return
    end if
    m.osdTimer = CreateObject("roSGNode", "Timer")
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
sub SyncVodDurationFromVideo()
    if m.osdMode <> "vod" or m.video = invalid then return
    st = SafeStr(m.video.state)
    if st <> "playing" and st <> "paused" then return
    vd = m.video.duration
    if vd <> invalid and vd > 0 then m.vodDuration = Int(vd)
end sub
sub UpdateVodOsdMeta()
    if m.vodCoverPoster <> invalid and SafeStr(m.vodCoverPoster.uri) = ""
        ApplyVodCoverUrls(m.top.vodPosterUrls)
    end if
    catTxt = SafeStr(m.top.channelCategory).Trim()
    if catTxt = "" then catTxt = "Películas"
    m.osdCategory.text = UCase(catTxt)

    codecTxt = SafeStr(m.top.detectedVideoCodec).Trim()
    qTxt = ""
    audTxt = ""
    if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
        v = m.vodVariants[m.vodVariantIdx]
        if codecTxt = "" then codecTxt = SafeStr(v.codec).Trim()
        qTxt = SafeStr(v.quality).Trim()
        if qTxt = "" and v.height <> invalid and v.height > 0 then qTxt = v.height.ToStr() + "p"
        if m.tsAudioTracks <> invalid and m.tsActiveAudioIdx >= 0 and m.tsActiveAudioIdx < m.tsAudioTracks.Count()
            audTxt = SingleLangName(SafeStr(m.tsAudioTracks[m.tsActiveAudioIdx].lang))
        else if SafeStr(v.audioInfo) <> ""
            audItems = GetAudioChoices()
            audTxt = ActiveLabelOf(audItems, LangName(SafeStr(v.audioInfo)))
        end if
    end if
    if audTxt = "" then audTxt = "Audio"

    topQual = ""
    if codecTxt <> ""
        shortCodec = codecTxt.Replace("H.265/", "").Replace("H.264/", "")
        topQual = shortCodec
    end if
    if qTxt <> ""
        if topQual <> "" then topQual = topQual + " · " + qTxt else topQual = qTxt
    end if
    if topQual = "" then topQual = "VOD"
    if m.vodTopQualLbl <> invalid then m.vodTopQualLbl.text = UCase(topQual)

    pillStr = audTxt
    if qTxt <> "" and Instr(1, pillStr, qTxt) = 0 then pillStr = pillStr + " · " + qTxt
    if m.vodAudioPillLbl <> invalid then m.vodAudioPillLbl.text = pillStr

    SyncVodDurationFromVideo()
    metaSub = catTxt
    if m.vodDuration > 0
        hrs = m.vodDuration \ 3600
        mins = (m.vodDuration mod 3600) \ 60
        durNice = ""
        if hrs > 0 then durNice = hrs.ToStr() + "h " + mins.ToStr() + "m" else durNice = mins.ToStr() + " min"
        metaSub = metaSub + "  ·  " + durNice
    end if
    if codecTxt <> "" then metaSub = metaSub + "  ·  " + codecTxt
    m.osdProgram.text = metaSub
end sub
sub UpdateVodProgress(posn as Dynamic)
    if m.osdMode <> "vod" then return
    p = posn
    if p = invalid or p < 0 then p = 0
    SyncVodDurationFromVideo()
    isPaused = (m.uiPaused = true)
    if m.video <> invalid
        vst = SafeStr(m.video.state)
        if vst = "paused"
            isPaused = true
        else if vst = "playing"
            isPaused = false
        end if
    end if
    if m.vodPlayIcon <> invalid then m.vodPlayIcon.visible = isPaused
    if m.vodPauseIcon <> invalid then m.vodPauseIcon.visible = not isPaused
    if m.vodElapsedLbl <> invalid then m.vodElapsedLbl.text = FmtTime(Int(p))
    if m.vodDuration <> invalid and m.vodDuration > 0
        frac = p / m.vodDuration
        if frac < 0 then frac = 0
        if frac > 1 then frac = 1
        fillW = Int(1112 * frac)
        if fillW < 6 and p > 0 then fillW = 6
        m.progressFill.width = fillW
        m.progressFill.visible = true
        if m.progressKnobHalo <> invalid
            m.progressKnobHalo.translation = [428 + fillW - 12, 931]
            m.progressKnobHalo.visible = true
        end if
        if m.progressKnob <> invalid
            m.progressKnob.translation = [428 + fillW - 8, 935]
            m.progressKnob.visible = true
        end if
        if m.vodTotalLbl <> invalid then m.vodTotalLbl.text = FmtTime(m.vodDuration)
    else
        m.progressFill.width = 0
        m.progressFill.visible = true
        if m.progressKnobHalo <> invalid then m.progressKnobHalo.visible = false
        if m.progressKnob <> invalid then m.progressKnob.visible = false
        if m.vodTotalLbl <> invalid then m.vodTotalLbl.text = "--:--"
    end if
end sub
sub RetireOsdTimer()
    previousTimer = m.osdTimer
    m.osdTimer = invalid
    if previousTimer <> invalid then previousTimer.control = "stop"
end sub
sub HideOSD(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.osdTimer = invalid then return
    if not timer.IsSameNode(m.osdTimer) then return
    m.osd.visible = false
    m.liveOsd.visible = false
end sub
sub OnVideoState(event as Object)
    if m.osdMode = "vod"
        if m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
        ' El video sigue siendo de la sesión previa hasta la respuesta.
        if m.bridgeTask <> invalid then return
        if m.vodPlaybackState = "PLAYBACK_FAILED"
            ' El rechazo no inicia video. STOP retira el contenido.
            if m.bridgeUsed and not m.playingBridge then return
            if m.video.content = invalid then return
        end if
    end if
    state = event.GetData()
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
    if state = "error"
        print "[XuperVideo] state=error mode="; m.osdMode; " errCode="; m.video.errorCode
    else if state = "playing"
        print "[XuperVideo] state=playing mode="; m.osdMode; " videoFormat="; m.video.videoFormat; " audioFormat="; m.video.audioFormat
    end if
    if m.osdMode = "live" and not m.acceptLiveVideoEvents then return
    elapsed = 0
    if m.playStartedAt > 0 then elapsed = CreateObject("roDateTime").AsSeconds() - m.playStartedAt
    opLabel = "LIVE"
    opGen = m.liveGen
    if m.osdMode = "vod"
        opLabel = "VOD"
        opGen = m.vodGen
    end if
    m.previousVideoState = state
    if m.osdMode = "vod" and m.vodIgnoreTerminal
        if state = "error" and (m.vodSourceInstalled <> true or currentState <> "error") then return
        if state = "finished" or state = "stopped" or state = "closed" then return
    end if
    if m.osdMode = "vod" and (state = "buffering" or state = "playing") then m.vodIgnoreTerminal = false
    if m.osdMode = "vod" and m.vodPlaybackState = "PLAYBACK_FAILED"
        if state = "finished" or state = "stopped" or state = "closed"
            return
        end if
    end if
    if m.osdMode = "vod"
        if state = "buffering"
            ArmVodWatchdog("buffering")
        else if state = "playing" or state = "paused" or state = "error" or state = "finished" or state = "stopped" or state = "closed"
            RetireVodWatchdog()
        end if
    end if
    if state = "error" and m.osdMode = "vod" and m.playingVod = true and IsFormatError()
        CapturePlaybackError()
        m.playingVod = false
        if TryNextVodVariant("format") then return
        SetVodPlaybackState("PLAYBACK_FAILED")
        SetPlaybackUiState("nocodec")
        m.top.state = "nocodec"
        return
    end if
    if state = "error" and m.osdMode = "vod" and m.playingVod = true and m.vodUrls <> invalid
        m.vodUrlIdx = m.vodUrlIdx + 1
        if m.vodUrlIdx < m.vodUrls.Count()
            SetPlaybackUiState("loading")
            PlayVodUrlAt(m.vodUrlIdx)
            return
        end if
        if TryNextVodVariant("hosts_agotados") then return
    end if
    if state = "error" and m.osdMode = "live" and m.liveBackupUrls <> invalid and m.liveBackupUrls.Count() > 0
        nextLiveUrl = m.liveBackupUrls.Shift()
        nextLiveHeaders = m.streamHeaders
        if m.liveBackupHeaders <> invalid and m.liveBackupHeaders.Count() > 0
            nextLiveHeaders = m.liveBackupHeaders.Shift()
        end if
        if nextLiveUrl <> invalid and nextLiveUrl <> ""
            SetPlaybackUiState("loading")
            PlayUrl(nextLiveUrl, nextLiveHeaders)
            return
        end if
    end if
    if state = "playing" or state = "error" or state = "closed" then m.playingVod = false
    if m.osdMode = "vod"
        if state = "playing"
            SetVodPlaybackState("PLAYBACK_PLAYING")
        else if state = "error"
            CapturePlaybackError()
            SetVodPlaybackState("PLAYBACK_FAILED")
        else if state = "finished"
            SetVodPlaybackState("PLAYBACK_FINISHED")
        end if
    end if
    if state = "playing"
        m.uiPaused = false
        AutoSelectSpanishAudio()
        if m.osdMode = "vod" and m.pendingVodSeek <> invalid and m.pendingVodSeek > 0
            seekTarget = m.pendingVodSeek
            m.pendingVodSeek = 0
            m.video.seek = seekTarget
        end if
        if m.osdMode = "vod" and m.osd.visible
            UpdateVodOsdMeta()
            UpdateVodProgress(CurPos())
            if m.osdTimer <> invalid
                m.osdTimer.control = "stop"
                m.osdTimer.control = "start"
            end if
        end if
        if m.menuOpen then RenderPlayerMenu()
    else if state = "paused" and m.osdMode = "vod"
        m.uiPaused = true
        if not m.menuOpen then ShowOSD()
    end if
    m.top.stateGeneration = m.liveGen
    m.top.state = state
    SetPlaybackUiState(state)
end sub

sub ArmVodWatchdog(kind as String)
    if m.vodWatchdogEnabled <> true or m.osdMode <> "vod" then return
    if m.video = invalid or m.video.content = invalid or m.vodWatchTimer <> invalid then return
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return
    timer.AddField("vodGeneration", "integer", false)
    timer.AddField("playbackAttempt", "integer", false)
    timer.AddField("watchKind", "string", false)
    timer.vodGeneration = m.vodGen
    timer.playbackAttempt = m.audioMenuPlaybackSerial
    timer.watchKind = kind
    ' Perfil inicial local: conservar plazos de inicio y buffering usados en Live.
    timer.duration = 15
    if kind = "buffering" then timer.duration = 20
    timer.repeat = false
    timer.ObserveField("fire", "OnVodWatchdog")
    m.vodWatchTimer = timer
    timer.control = "start"
end sub

sub RetireVodWatchdog()
    timer = m.vodWatchTimer
    m.vodWatchTimer = invalid
    if timer <> invalid then timer.control = "stop"
end sub

sub OnVodWatchdog(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodWatchTimer = invalid then return
    if not timer.IsSameNode(m.vodWatchTimer) then return
    if timer.vodGeneration <> m.vodGen or timer.playbackAttempt <> m.audioMenuPlaybackSerial then return
    RetireVodWatchdog()
    if m.osdMode <> "vod" or m.video = invalid or m.video.content = invalid then return
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" then return
    state = SafeStr(m.video.state)
    if timer.watchKind = "buffering" and state <> "buffering" then return
    if state = "playing" or state = "paused" or state = "error" or state = "finished" or state = "closed" then return
    m.playingVod = false
    m.vodSourceInstalled = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    m.video.control = "stop"
    m.video.content = invalid
    m.top.lastErrorCode = -1006
    m.top.lastErrorMessage = "Tiempo de espera agotado"
    m.top.lastErrorDetail = "vod_timeout_" + timer.watchKind
    SetPlaybackUiState("timeout")
    m.top.state = "error"
end sub

sub SetPlaybackUiState(state as String)
    busy = state = "loading" or state = "buffering"
    if m.spinner <> invalid
        m.spinner.visible = busy
        if busy
            m.spinner.control = "start"
        else
            m.spinner.control = "stop"
        end if
    end if
    status = ""
    if state = "loading"
        status = "Preparando reproducción…"
    else if state = "buffering"
        status = "Cargando contenido…"
    else if state = "timeout"
        status = "Tiempo de espera agotado"
    else if state = "error"
        status = "No se pudo reproducir"
    else if state = "nocodec"
        status = "Formato incompatible"
    end if
    if m.playbackStatus <> invalid
        m.playbackStatus.message = status
        m.playbackStatus.visible = status <> ""
    end if
end sub

sub OnAvailableAudioTracks(event as Object)
    ' Una notificación en cola puede llegar después de retirar el contenido.
    if m.video = invalid or m.video.content = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    AutoSelectSpanishAudio()
    if m.menuOpen then RenderPlayerMenu()
end sub
sub AutoSelectSpanishAudio()
    if m.manualAudioSet = true or m.autoAudioPicked = true then return
    if m.video = invalid then return
    at = m.video.availableAudioTracks
    if at = invalid or at.Count() = 0 then return
    ' La lista puede crecer después del primer aviso.
    if at.Count() = 1 then return
    bestTid = ""
    bestRank = 999
    curTid = GetActiveAudioTrackId()
    varTokens = invalid
    for i = 0 to at.Count() - 1
        t = at[i]
        tid = NativeAudioTrackId(t)
        lang = SafeStr(t.Language)
        tName = SafeStr(t.Name)
        desc = SafeStr(t.Description)
        r1 = AudioTokenPenalty(lang)
        r2 = AudioTokenPenalty(tName)
        r3 = AudioTokenPenalty(desc)
        rank = r1
        if r2 < rank then rank = r2
        if r3 < rank then rank = r3
        if rank = 1000 and (lang = "" or LCase(lang) = "und") and m.vodVariants <> invalid and m.vodVariants.Count() > 0
            if varTokens = invalid then varTokens = VodVariantAudioTokens()
            if i < varTokens.Count() then rank = AudioTokenPenalty(varTokens[i])
        end if
        ' Solo auto-seleccionar si la pista es español/latino/castellano (<= 200)
        if tid <> "" and rank <= 200 and rank < bestRank
            bestRank = rank
            bestTid = tid
        end if
    end for
    if bestTid = "" then return
    m.autoAudioPicked = true
    if bestTid <> curTid
        m.video.audioTrack = bestTid
        print "[XuperAudio] Auto-seleccionado Español track="; bestTid
    end if
end sub
sub OnPosition(event as Object)
    if m.video = invalid or m.video.content = invalid then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    posn = event.GetData()
    if posn = invalid or posn <> m.video.position then return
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
    ss = Right("0" + sec.ToStr(), 2)
    if h > 0
        return h.ToStr() + ":" + Right("0" + mn.ToStr(), 2) + ":" + ss
    end if
    return mn.ToStr() + ":" + ss
end function
sub OnControlChanged(event as Object)
    if event.GetData() = "stop"
        RetireVodWatchdog()
        SetPlaybackUiState("none")
        ClosePlayerMenu()
        m.pendingVodSeek = 0
        m.preserveSubsOnPlay = false
        m.vodGen = m.vodGen + 1
        m.liveGen = m.liveGen + 1
        m.acceptLiveVideoEvents = false
        if m.vodPlaybackState <> "PLAYBACK_FAILED" then SetVodPlaybackState("PLAYBACK_CANCELLED")
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        if m.licTask <> invalid then m.licTask.control = "STOP"
        if m.probeTask <> invalid then m.probeTask.control = "STOP"
        if m.bridgeTask <> invalid then m.bridgeTask.control = "STOP"
        StopTsProxy()
        StopVodDurTask()
        if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
        m.slbTask = invalid
        m.licTask = invalid
        m.probeTask = invalid
        m.bridgeTask = invalid
        m.vodFallbackTimer = invalid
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
        if m.proxyTask <> invalid
            m.proxyTask.control = "STOP"
            m.proxyTask = invalid
        end if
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

function ScreenFormats() as Object
    return [
        { name: "Original (Auto)", x: 0,    y: 0,    w: 1920, h: 1080 },
        { name: "Zoom Cine (115%)", x: -144, y: -81,  w: 2208, h: 1242 },
        { name: "Llenar Pantalla (134%)", x: -326, y: -184, w: 2572, h: 1448 },
        { name: "Zoom Máximo (150%)", x: -480, y: -270, w: 2880, h: 1620 },
        { name: "Compacto (92%)", x: 77,   y: 43,   w: 1766, h: 994 }
    ]
end function

sub ApplyScreenFormat()
    if m.video = invalid then return
    if SafeStr(m.top.displayMode) = "embedded" then return
    fmts = ScreenFormats()
    if m.screenModeIdx = invalid or m.screenModeIdx < 0 or m.screenModeIdx >= fmts.Count() then m.screenModeIdx = 0
    f = fmts[m.screenModeIdx]
    if m.videoFrame <> invalid then m.videoFrame.clippingRect = [0, 0, 1920, 1080]
    m.video.translation = [f.x, f.y]
    m.video.width = f.w
    m.video.height = f.h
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
    cfgs = SubSizeConfigs()
    if m.subSizeIdx = invalid or m.subSizeIdx < 0 or m.subSizeIdx >= cfgs.Count() then m.subSizeIdx = 1
    px = cfgs[m.subSizeIdx].px
    f = CreateObject("roSGNode", "Font")
    f.uri = "font:BoldSystemFontFile"
    f.size = px
    m.subLabel.font = f
    m.subShadow.font = f
end sub

function OpenPlayerMenu(mode = "" as String) as Boolean
    if SafeStr(m.top.displayMode) = "embedded" then return false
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

function GetAudioChoices() as Object
    items = []
    at = invalid
    if m.video <> invalid then at = m.video.availableAudioTracks
    curTrack = GetActiveAudioTrackId()
    if at <> invalid and at.Count() > 0
        varTokens = invalid
        matchedAny = false
        idx = 0
        for each t in at
            tid = NativeAudioTrackId(t)
            ' El ciclo rápido debe avanzar a una identidad distinta y seleccionable.
            duplicate = false
            for each choice in items
                if choice.trackId = tid then duplicate = true : exit for
            end for
            if tid <> "" and not duplicate
                lang = SafeStr(t.Language)
                if (lang = "" or LCase(lang) = "und") and m.vodVariants <> invalid and m.vodVariants.Count() > 0
                    if varTokens = invalid then varTokens = VodVariantAudioTokens()
                    if idx < varTokens.Count() then lang = varTokens[idx]
                end if
                tName = SafeStr(t.Name)
                lbl = ""
                if lang <> "" then lbl = LangName(lang)
                if tName <> "" and LCase(tName) <> LCase(lbl)
                    if lbl <> "" then lbl = lbl + " (" + tName + ")" else lbl = tName
                end if
                if lbl = "" then lbl = "Audio " + (idx + 1).ToStr()
                isAct = (tid <> "" and tid = curTrack)
                if isAct then matchedAny = true
                items.Push({ kind: "native", trackId: tid, label: lbl, active: isAct })
            end if
            idx = idx + 1
        end for
        if not matchedAny and items.Count() > 0 then items[0].active = true
    end if
    if items.Count() <= 1 and m.osdMode = "vod" and m.tsSelectable = true and m.playingBridge <> true
        tsList = m.tsAudioTracks
        if tsList = invalid
            vt = VodVariantAudioTokens()
            if vt.Count() > 1
                tsList = []
                for vi = 0 to vt.Count() - 1
                    tsList.Push({ idx: vi, lang: vt[vi] })
                end for
            end if
        end if
        if tsList <> invalid and tsList.Count() > 1
            curTsIdx = m.tsActiveAudioIdx
            tsItems = []
            for ti = 0 to tsList.Count() - 1
                tk = tsList[ti]
                tLang = SafeStr(tk.lang)
                tLbl = SingleLangName(tLang)
                if tLbl = "" or tLbl = "Idioma" then tLbl = "Audio " + (ti + 1).ToStr()
                tsItems.Push({
                    kind: "tsidx",
                    idx: ti,
                    label: tLbl + " (Pista " + (ti + 1).ToStr() + ")",
                    active: (ti = curTsIdx)
                })
            end for
            return tsItems
        end if
    end if
    if items.Count() <= 1 and m.osdMode = "vod" and m.vodVariants <> invalid and m.vodVariants.Count() > 1
        seenMc = {}
        curMc = ""
        if m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
            curMc = SafeStr(m.vodVariants[m.vodVariantIdx].mediaCode)
        end if
        vodItems = []
        for i = 0 to m.vodVariants.Count() - 1
            v = m.vodVariants[i]
            mc = SafeStr(v.mediaCode)
            if mc <> "" and seenMc[mc] = invalid
                seenMc[mc] = true
                vodItems.Push({
                    kind: "variant",
                    varIdx: i,
                    mediaCode: mc,
                    label: VodVariantLabel(v),
                    active: (mc = curMc)
                })
            end if
        end for
        if vodItems.Count() > 1
            return vodItems
        end if
    end if
    if items.Count() = 0
        lblDef = "Por defecto"
        if SafeStr(m.video.audioFormat) <> "" then lblDef = "Por defecto (" + UCase(SafeStr(m.video.audioFormat)) + ")"
        items.Push({ kind: "none", trackId: "", label: lblDef, active: true })
    end if
    return items
end function

function GetSubChoices() as Object
    items = []
    offActive = (m.subLangIdx < 0 and SafeStr(m.nativeSubTrack) = "")
    items.Push({ kind: "off", label: "Apagados (Off)", active: offActive })
    if m.vodSubs <> invalid and m.vodSubs.Count() > 0
        for i = 0 to m.vodSubs.Count() - 1
            s = m.vodSubs[i]
            items.Push({
                kind: "srt",
                idx: i,
                url: SafeStr(s.url),
                label: LangName(SafeStr(s.lang)) + " (SRT)",
                active: (m.subLangIdx = i)
            })
        end for
    end if
    st = invalid
    if m.video <> invalid then st = m.video.availableSubtitleTracks
    if st <> invalid and st.Count() > 0
        nIdx = 0
        nativeTrackIds = CreateObject("roAssociativeArray")
        nativeTrackIds.SetModeCaseSensitive()
        for each t in st
            tid = SafeStr(t.TrackName)
            if tid = "" then tid = SafeStr(t.Track)
            if tid <> "" and not nativeTrackIds.DoesExist(tid)
                nativeTrackIds[tid] = true
                desc = SafeStr(t.Description)
                if desc = "" then desc = SafeStr(t.Name)
                lang = SafeStr(t.Language)
                lbl = ""
                if lang <> "" then lbl = LangName(lang)
                if desc <> "" and LCase(desc) <> LCase(lbl)
                    if lbl <> "" then lbl = lbl + " (" + desc + ")" else lbl = desc
                end if
                if lbl = "" then lbl = "CC " + (nIdx + 1).ToStr()
                items.Push({
                    kind: "native",
                    trackId: tid,
                    label: lbl + " (CC)",
                    active: (m.nativeSubTrack = tid)
                })
                nIdx = nIdx + 1
            end if
        end for
    end if
    return items
end function

function GetQualityChoices() as Object
    items = []
    if m.osdMode = "vod" and m.vodVariants <> invalid and m.vodVariants.Count() > 0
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
                sc = 0
                if v.score <> invalid then sc = Int(v.score)
                items.Push({
                    kind: "variant",
                    varIdx: i,
                    height: h,
                    score: sc,
                    shortLabel: VodQualityShort(v),
                    label: VodQualityOptionLabel(v, includeAudio),
                    active: (mc = curMc)
                })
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
        fmtInfo = SafeStr(m.video.videoFormat)
        audInfo = SafeStr(m.video.audioFormat)
        lbl = "Automática"
        if fmtInfo <> "" then lbl = Hardware_CodecLabel(fmtInfo)
        if lbl = "" then lbl = fmtInfo
        if audInfo <> "" then lbl = lbl + " · " + UCase(audInfo)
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

function ActiveLabelOf(items as Object, fallback as String) as String
    for each it in items
        if it.active = true then return SafeStr(it.label)
    end for
    return fallback
end function

function BuildPlayerMenuRows() as Object
    audioItems = GetAudioChoices()
    subItems = GetSubChoices()
    fmts = ScreenFormats()
    screenVal = fmts[m.screenModeIdx].name
    audioVal = ActiveLabelOf(audioItems, "Por defecto")
    if audioItems.Count() > 1 then audioVal = audioVal + " (" + audioItems.Count().ToStr() + ")"
    subVal = ActiveLabelOf(subItems, "Apagados")
    if subItems.Count() > 1 and m.subLangIdx < 0 and SafeStr(m.nativeSubTrack) = ""
        subVal = "Apagados (" + (subItems.Count() - 1).ToStr() + " disp.)"
    end if

    rows = []
    if m.menuMode = "live"
        favVal = Tern(m.top.isFavorite = true, "★ En Favoritos", "☆ Agregar")
        rows.Push({ id: "guide",  label: "Lista de canales",     val: "Abrir guía",     hasSub: false })
        rows.Push({ id: "audio",  label: "Idioma / Audio",       val: audioVal,         hasSub: true })
        rows.Push({ id: "subs",   label: "Subtítulos (CC)",      val: subVal,           hasSub: true })
        rows.Push({ id: "screen", label: "Formato de pantalla",  val: screenVal,        hasSub: true })
        rows.Push({ id: "fav",    label: "Favorito",             val: favVal,           hasSub: false })
        rows.Push({ id: "exit",   label: "Salir de TV en vivo",  val: "Inicio",         hasSub: false })
    else
        isPaused = (m.video <> invalid and m.video.state = "paused")
        playVal = Tern(isPaused, "▶ Reanudar", "⏸ Pausar")
        cfgs = SubSizeConfigs()
        sign = "+"
        if m.subOffset < 0 then sign = ""
        subCfgVal = sign + Str(m.subOffset).Trim() + "s · " + cfgs[m.subSizeIdx].name
        qItems = GetQualityChoices()
        qVal = ActiveLabelOf(qItems, "Automática")
        if qItems.Count() > 1
            for each qi in qItems
                if qi.active = true and SafeStr(qi.shortLabel) <> ""
                    qVal = SafeStr(qi.shortLabel) + " (" + qItems.Count().ToStr() + " disp.)"
                    exit for
                end if
            end for
        end if
        rows.Push({ id: "playpause", label: "Reproducción",        val: playVal,   hasSub: false })
        rows.Push({ id: "quality",   label: "Calidad de video",    val: qVal,      hasSub: true })
        rows.Push({ id: "audio",     label: "Idioma / Audio",      val: audioVal,  hasSub: true })
        rows.Push({ id: "subs",      label: "Subtítulos",          val: subVal,    hasSub: true })
        rows.Push({ id: "subcfg",    label: "Sync y tamaño sub.",  val: subCfgVal, hasSub: true })
        rows.Push({ id: "screen",    label: "Formato de pantalla", val: screenVal, hasSub: true })
        rows.Push({ id: "exit",      label: "Salir del video",     val: "Volver",  hasSub: false })
    end if
    return rows
end function

sub SwitchVodVariantByIndex(targetIdx as Integer)
    if m.vodVariants = invalid or targetIdx < 0 or targetIdx >= m.vodVariants.Count() then return
    if targetIdx = m.vodVariantIdx then return
    cur = CurPos()
    if cur > 3 then m.pendingVodSeek = cur
    m.preserveSubsOnPlay = (m.subLangIdx >= 0)
    m.vodVariantIdx = targetIdx
    m.vodUrlIdx = 0
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.playingVod = false
    RetireVodSelection()
    if m.video <> invalid then m.video.control = "stop"
    SetVodPlaybackState("PLAYBACK_LOADING")
    SetPlaybackUiState("loading")
    hevcOk = (m.hardwareInfo <> invalid and m.hardwareInfo.hevc = true)
    vSel = m.vodVariants[targetIdx]
    if SafeStr(vSel.codec) <> "" then m.top.detectedVideoCodec = SafeStr(vSel.codec)
    UpdateVodOsdMeta()
    supported = Hardware_CodecSupported(m.hardwareInfo, SafeStr(vSel.codec))
    if not hevcOk and supported <> invalid and (vSel.score >= 20000 or supported = false) and ReadVideoBridgeHost() <> ""
        TryStartVodViaBridge(vSel)
    else
        PlayVodUrl()
    end if
end sub

sub ApplyAudioChoice(it as Object)
    if it = invalid then return
    if it.kind = "native" and SafeStr(it.trackId) <> ""
        m.manualAudioSet = true
        m.video.audioTrack = SafeStr(it.trackId)
        FlashAV("Audio: " + SafeStr(it.label))
    else if it.kind = "tsidx" and it.idx <> invalid and m.tsSelectable = true
        m.manualAudioSet = true
        m.vodTargetAudioIdx = it.idx
        resumePos = CurPos()
        if resumePos > 3 then m.pendingVodSeek = resumePos
        m.preserveSubsOnPlay = true
        FlashAV("Audio: " + SafeStr(it.label))
        PlayVodUrlAt(m.vodUrlIdx)
    else if it.kind = "variant" and it.varIdx <> invalid
        m.manualAudioSet = true
        FlashAV("Cambiando audio: " + SafeStr(it.label))
        SwitchVodVariantByIndex(it.varIdx)
    else
        FlashAV("Audio único disponible")
    end if
end sub

sub ApplySubChoice(it as Object)
    if it = invalid then return
    if it.kind = "off"
        m.subLangIdx = -1
        m.nativeSubTrack = ""
        SubOff()
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        FlashAV("Subtítulos: Apagados")
    else if it.kind = "srt"
        m.nativeSubTrack = ""
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "Off"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = ""
        m.subLangIdx = it.idx
        FlashAV("Subtítulos: " + SafeStr(it.label))
        LoadSub(SafeStr(it.url))
    else if it.kind = "native" and SafeStr(it.trackId) <> ""
        SubOff()
        m.subLangIdx = -1
        m.nativeSubTrack = SafeStr(it.trackId)
        if m.video.HasField("globalCaptionMode") then m.video.globalCaptionMode = "On"
        if m.video.HasField("subtitleTrack") then m.video.subtitleTrack = m.nativeSubTrack
        FlashAV("Subtítulos: " + SafeStr(it.label))
    end if
end sub

sub ApplySubItemChoice(subMode as String, it as Object)
    if it = invalid then return
    if subMode = "audio"
        ApplyAudioChoice(it)
    else if subMode = "subs"
        ApplySubChoice(it)
    else if subMode = "quality"
        if it.kind = "variant" and it.varIdx <> invalid
            FlashAV("Calidad: " + SafeStr(it.shortLabel))
            SwitchVodVariantByIndex(it.varIdx)
        else
            FlashAV(SafeStr(it.label))
        end if
    else if subMode = "screen"
        m.screenModeIdx = it.idx
        SavePlayerPrefInt("screen_mode", m.screenModeIdx)
        ApplyScreenFormat()
        FlashAV("Pantalla: " + SafeStr(it.label))
    else if subMode = "subcfg"
        if it.kind = "sync"
            NudgeSub(it.delta)
        else if it.kind = "syncReset"
            m.subOffset = 0.0
            RenderSubAt(SubtitlePosition())
            FlashAV("Sub sync: 0.0s")
        else if it.kind = "subsize"
            m.subSizeIdx = it.idx
            SavePlayerPrefInt("sub_size", m.subSizeIdx)
            ApplySubSize()
            cfgs = SubSizeConfigs()
            FlashAV("Tamaño subtítulos: " + cfgs[m.subSizeIdx].name)
        end if
    end if
end sub

sub QuickCycleRow(rowId as String, stepDir as Integer)
    if rowId = "screen"
        fmts = ScreenFormats()
        m.screenModeIdx = (m.screenModeIdx + stepDir + fmts.Count()) mod fmts.Count()
        SavePlayerPrefInt("screen_mode", m.screenModeIdx)
        ApplyScreenFormat()
        FlashAV("Pantalla: " + fmts[m.screenModeIdx].name)
    else if rowId = "subcfg"
        NudgeSub(stepDir * 0.5)
    else if rowId = "audio" or rowId = "subs" or rowId = "quality"
        items = GetSubListForMode(rowId)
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
    m.menuRows = BuildPlayerMenuRows()
    if m.menuRows.Count() = 0 then return true
    if m.menuCursor >= m.menuRows.Count() then m.menuCursor = m.menuRows.Count() - 1
    if m.menuCursor < 0 then m.menuCursor = 0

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
            if subMode <> "subcfg"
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
    else if key = "play"
        if m.osdMode = "vod"
            if m.video.state = "paused"
                m.video.control = "resume"
            else
                m.video.control = "pause"
            end if
            RenderPlayerMenu()
        end if
        return true
    else if key = "OK"
        if curRow.id = "playpause"
            if m.video.state = "paused"
                m.video.control = "resume"
            else
                m.video.control = "pause"
            end if
            RenderPlayerMenu()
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

    scrim = m.playerMenu.CreateChild("Rectangle")
    scrim.width = 1920 : scrim.height = 1080 : scrim.color = "0x05060C99"

    hasSub = (m.menuSubMode <> "")
    if m.menuSubMode <> "audio"
        m.menuAudioKey = ""
        m.menuAudioDirty = false
    end if
    if m.menuSubMode <> "subs"
        m.menuSubtitleKey = ""
        m.menuSubtitleDirty = false
    end if
    MAIN_W = 810
    SUB_W  = 590
    GAP_X  = 24
    TOTAL_W = Tern(hasSub, MAIN_W + GAP_X + SUB_W, MAIN_W)
    PANEL_X = Int((1920 - TOTAL_W) / 2)
    ROW_H = 66
    ROW_STEP = 74
    PANEL_H = 176 + m.menuRows.Count() * ROW_STEP
    if PANEL_H < 480 then PANEL_H = 480
    PANEL_Y = Int((1080 - PANEL_H) / 2)

    panelBorder = m.playerMenu.CreateChild("Poster")
    panelBorder.uri = "pkg:/images/ui/card_white.9.png"
    panelBorder.translation = [PANEL_X - 2, PANEL_Y - 2]
    panelBorder.width = MAIN_W + 4 : panelBorder.height = PANEL_H + 4
    panelBorder.blendColor = "0xFFFFFF38"

    panel = m.playerMenu.CreateChild("Poster")
    panel.uri = "pkg:/images/ui/card_white.9.png"
    panel.translation = [PANEL_X, PANEL_Y]
    panel.width = MAIN_W : panel.height = PANEL_H
    panel.blendColor = "0x121624EE"

    accent = m.playerMenu.CreateChild("Rectangle")
    accent.translation = [PANEL_X + 18, PANEL_Y + 28] : accent.width = 5 : accent.height = 68 : accent.color = THEME_ACCENT()

    hdrTitle = m.playerMenu.CreateChild("Label")
    hdrTitle.translation = [PANEL_X + 36, PANEL_Y + 26]
    hdrTitle.width = MAIN_W - 72 : hdrTitle.height = 38
    hdrTitle.text = "MENÚ DE REPRODUCCIÓN"
    hdrTitle.font = FormatMenuText("", 26, true)
    hdrTitle.color = THEME_ACCENT_LT()

    hdrSub = m.playerMenu.CreateChild("Label")
    hdrSub.translation = [PANEL_X + 36, PANEL_Y + 66]
    hdrSub.width = MAIN_W - 72 : hdrSub.height = 32
    hdrSub.text = SafeStr(m.top.channelName)
    hdrSub.font = FormatMenuText("", 21, false)
    hdrSub.color = THEME_MUTED()
    hdrSub.ellipsisText = "..."

    for i = 0 to m.menuRows.Count() - 1
        r = m.menuRows[i]
        ry = PANEL_Y + 114 + i * ROW_STEP
        foc = (i = m.menuCursor)
        if foc and not hasSub
            rRing = m.playerMenu.CreateChild("Poster")
            rRing.uri = "pkg:/images/ui/pill_white.9.png"
            rRing.translation = [PANEL_X + 24, ry - 2]
            rRing.width = MAIN_W - 48 : rRing.height = ROW_H + 4
            rRing.blendColor = "0xFFFFFF66"
        end if
        rbg = m.playerMenu.CreateChild("Poster")
        rbg.uri = "pkg:/images/ui/pill_white.9.png"
        rbg.translation = [PANEL_X + 26, ry]
        rbg.width = MAIN_W - 52 : rbg.height = ROW_H
        rbg.blendColor = Tern(foc, Tern(hasSub, "0x2E1065EA", THEME_ACCENT()), "0x1A2033D8")

        if foc
            rbar = m.playerMenu.CreateChild("Rectangle")
            rbar.translation = [PANEL_X + 34, ry + 14] : rbar.width = 4 : rbar.height = ROW_H - 28 : rbar.color = "0xFFFFFFFF"
        end if

        rlbl = m.playerMenu.CreateChild("Label")
        rlbl.translation = [PANEL_X + 48, ry]
        rlbl.width = 320 : rlbl.height = ROW_H : rlbl.vertAlign = "center"
        rlbl.text = r.label
        rlbl.font = FormatMenuText("", 22, true)
        rlbl.color = "0xFFFFFFFF"

        valTxt = SafeStr(r.val)
        if r.hasSub = true then valTxt = valTxt + "  ▸"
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
    hint.text = Tern(hasSub, "▲▼ Elegir opción   ·   OK Aplicar   ·   ◀ / Atrás Volver", "▲▼ Elegir   ·   ◀▶ Cambiar rápido   ·   OK Lista   ·   Atrás Cerrar")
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
        VISIBLE_SUB = 7
        if m.menuSubCursor >= m.menuSubItems.Count() then m.menuSubCursor = m.menuSubItems.Count() - 1
        if m.menuSubCursor < 0 then m.menuSubCursor = 0
        startS = m.menuSubCursor - Int(VISIBLE_SUB / 2)
        if startS < 0 then startS = 0
        maxS = m.menuSubItems.Count() - VISIBLE_SUB
        if maxS < 0 then maxS = 0
        if startS > maxS then startS = maxS
        lastS = startS + VISIBLE_SUB - 1
        if lastS >= m.menuSubItems.Count() then lastS = m.menuSubItems.Count() - 1

        spanH = 148 + (lastS - startS + 1) * ROW_STEP
        if spanH < PANEL_H then spanH = PANEL_H

        sBorder = m.playerMenu.CreateChild("Poster")
        sBorder.uri = "pkg:/images/ui/card_white.9.png"
        sBorder.translation = [SUB_X - 2, PANEL_Y - 2]
        sBorder.width = SUB_W + 4 : sBorder.height = spanH + 4
        sBorder.blendColor = "0xFFFFFF38"

        spanel = m.playerMenu.CreateChild("Poster")
        spanel.uri = "pkg:/images/ui/card_white.9.png"
        spanel.translation = [SUB_X, PANEL_Y]
        spanel.width = SUB_W : spanel.height = spanH
        spanel.blendColor = "0x121624F2"

        sacc = m.playerMenu.CreateChild("Rectangle")
        sacc.translation = [SUB_X + 16, PANEL_Y + 34] : sacc.width = 4 : sacc.height = 40 : sacc.color = THEME_ACCENT_LT()

        subTitleMap = {
            audio: "IDIOMA / AUDIO",
            subs: "SUBTÍTULOS",
            subcfg: "SYNC Y TAMAÑO SUBTÍTULOS",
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
            sy = PANEL_Y + 114 + (j - startS) * ROW_STEP
            sfoc = (j = m.menuSubCursor)
            sact = (si.active = true)
            if sfoc
                srRing = m.playerMenu.CreateChild("Poster")
                srRing.uri = "pkg:/images/ui/pill_white.9.png"
                srRing.translation = [SUB_X + 22, sy - 2]
                srRing.width = SUB_W - 44 : srRing.height = ROW_H + 4
                srRing.blendColor = "0xFFFFFF66"
            end if
            sbg = m.playerMenu.CreateChild("Poster")
            sbg.uri = "pkg:/images/ui/pill_white.9.png"
            sbg.translation = [SUB_X + 24, sy]
            sbg.width = SUB_W - 48 : sbg.height = ROW_H
            sbg.blendColor = Tern(sfoc, THEME_ACCENT(), Tern(sact, "0x2E1065E8", "0x1A2033D8"))

            prefix = Tern(sact, "✓  ", "    ")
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

