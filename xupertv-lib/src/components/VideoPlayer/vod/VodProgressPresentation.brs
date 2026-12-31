sub SyncVodDurationFromVideo()
    if m.osdMode <> "vod" or m.video = invalid then return
    ' No aceptar relojes del renderer que aún conserva la fuente retirada.
    if m.vodSourceInstalled = false then return
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then return
    st = SafeStr(m.video.state)
    if st <> "playing" and st <> "paused" then return
    vd = m.video.duration
    durationType = LCase(Type(vd))
    numericDuration = durationType = "integer" or durationType = "roint" or durationType = "longinteger" or durationType = "rolonginteger" or durationType = "float" or durationType = "rofloat" or durationType = "double" or durationType = "rodouble"
    if not numericDuration
        m.vodPreviousNativeDuration = invalid
        return
    end if
    if vd <= 0
        m.vodPreviousNativeDuration = invalid
        return
    end if
    if vd = m.vodPreviousNativeDuration then return
    m.vodPreviousNativeDuration = invalid
    m.vodDuration = Int(vd)
    if m.vodDuration > 0 then m.vodNativeDurationConfirmed = true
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
    audTxt = "Idioma no confirmado"
    if m.vodVariants <> invalid and m.vodVariantIdx >= 0 and m.vodVariantIdx < m.vodVariants.Count()
        v = m.vodVariants[m.vodVariantIdx]
        if codecTxt = "" then codecTxt = SafeStr(v.codec).Trim()
        qTxt = SafeStr(v.quality).Trim()
        if qTxt = "" and v.height <> invalid and v.height > 0 then qTxt = v.height.ToStr() + "p"
    end if
    for each audioChoice in GetAudioChoices()
        if audioChoice.kind = "pending" or (audioChoice.active = true and (audioChoice.kind = "native" or audioChoice.kind = "tsidx"))
            label = SafeStr(audioChoice.label)
            if label <> "" then audTxt = label
            exit for
        end if
    end for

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
    positionType = LCase(Type(p))
    validPosition = positionType = "integer" or positionType = "roint" or positionType = "longinteger" or positionType = "rolonginteger" or positionType = "float" or positionType = "rofloat" or positionType = "double" or positionType = "rodouble"
    if validPosition then validPosition = p >= 0
    if m.vodSourceInstalled = false then validPosition = false
    if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then validPosition = false
    if not validPosition then p = 0
    if m.vodSeekBubble <> invalid and m.vodSeekIntent <> invalid
        intent = m.vodSeekIntent
        current = intent.generation = m.vodGen and intent.attempt = m.audioMenuPlaybackSerial and m.vodSourceInstalled = true
        if m.video = invalid then current = false
        if m.vodPlaybackState = "PLAYBACK_FAILED" or m.vodPlaybackState = "PLAYBACK_CANCELLED" or m.vodPlaybackState = "PLAYBACK_FINISHED" then current = false
        arrived = false
        if validPosition and Abs(p - intent.target) <= 2
            if intent.target > intent.origin and p > intent.origin then arrived = true
            if intent.target < intent.origin and p < intent.origin then arrived = true
        end if
        if not current or arrived then ClearVodSeekIntent()
    end if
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
    if m.vodPlayPauseHint <> invalid
        if isPaused then m.vodPlayPauseHint.text = "Reproducir" else m.vodPlayPauseHint.text = "Pausar"
    end if
    if m.vodElapsedLbl <> invalid
        m.vodElapsedLbl.text = "--:--"
        if validPosition then m.vodElapsedLbl.text = FmtTime(Int(p))
    end if
    durationType = LCase(Type(m.vodDuration))
    validDuration = durationType = "integer" or durationType = "roint" or durationType = "longinteger" or durationType = "rolonginteger" or durationType = "float" or durationType = "rofloat" or durationType = "double" or durationType = "rodouble"
    if validDuration then validDuration = m.vodDuration > 0
    if validPosition and validDuration
        frac = p / m.vodDuration
        if frac < 0 then frac = 0
        if frac > 1 then frac = 1
        fillW = Int(1112 * frac)
        if fillW < 6 and p > 0 then fillW = 6
        m.progressFill.width = fillW
        m.progressFill.visible = true
        if m.progressKnobHalo <> invalid
            m.progressKnobHalo.translation = [428 + fillW - 12, 815]
            m.progressKnobHalo.visible = true
        end if
        if m.progressKnob <> invalid
            m.progressKnob.translation = [428 + fillW - 8, 819]
            m.progressKnob.visible = true
        end if
        if m.vodTotalLbl <> invalid
            ' El restante se obtiene del reloj de reproducción, no del búfer.
            m.vodTotalLbl.text = "--:--"
            if p <= m.vodDuration then m.vodTotalLbl.text = "-" + FmtTime(Int(m.vodDuration) - Int(p))
        end if
    else
        m.progressFill.width = 0
        m.progressFill.visible = true
        if m.progressKnobHalo <> invalid then m.progressKnobHalo.visible = false
        if m.progressKnob <> invalid then m.progressKnob.visible = false
        if m.vodTotalLbl <> invalid then m.vodTotalLbl.text = "--:--"
    end if
end sub
