sub SyncVodDurationFromVideo()
    if m.osdMode <> "vod" or m.video = invalid then return
    st = SafeStr(m.video.state)
    if st <> "playing" and st <> "paused" then return
    vd = m.video.duration
    if vd = invalid or vd <= 0
        m.vodPreviousNativeDuration = invalid
        return
    end if
    if vd = m.vodPreviousNativeDuration then return
    m.vodPreviousNativeDuration = invalid
    m.vodDuration = Int(vd)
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
