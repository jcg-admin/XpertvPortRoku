sub RetireOsdTimer()
end sub
sub ClearAvFeedback()
end sub
sub RetireVodWatchdog()
end sub
sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub RetireVodFallbackTimer()
end sub
sub StopPcBridge()
end sub
sub CharacterizeSameVodTitle()
    VerifySameVodRetry("movie", "", "playVod", 87026)
    VerifySameVodRetry("episode", "fixture-series", "playVodEp", 0)
end sub
sub VerifySameVodRetry(kind as String, seriesId as String, operation as String, columnId as Integer)
    StartMenuFixture()
    m.top.FindNode = MissingVodMenuNode
    m.requested = []
    m.liveGen = 2
    for each key in ["osd", "liveOsd", "osdTitle", "osdCategory", "osdProgram", "osdChNumber", "osdLogo", "liveBadge", "liveBadgeLbl", "directoBadge", "directoLbl", "progressFill"]
        m[key] = {}
    end for
    route = { cdn_list:[{ tag:"vod", main_addr:"source.invalid", url_list:[{ url:"fixture-cdn", tag:"free" }] }] }
    oldVariant = Variant("H.264/AVC")
    oldVariant.mediaCode = "old-license"
    newVariant = Variant("H.264/AVC")
    newVariant.mediaCode = "retried-license"
    m.top.columnId = columnId
    m.top.vodSeriesContentId = seriesId
    ' Se entrega explícitamente el aviso del campo alwaysNotify, sin afirmar el orden nativo.
    SelectFixtureVodTitle("same-title")
    previous = m.vodGen
    oldLic = m.licTask
    oldSlb = m.slbTask
    OnVodLicResp(VodPortalNotice(oldLic, { variants:[oldVariant], subs:[{lang:"spa", url:"old.srt"}], duration:90 }))
    OnVodSlbResp(VodPortalNotice(oldSlb, route))
    m.video.position = 46
    m.video.content = {}
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.probeTask = VodPortalTask("old-probe")
    OnControlChanged(VodPortalNotice(invalid, "stop"))
    SelectFixtureVodTitle("same-title")
    licenseRequest = m.requested[3]
    contextMatches = licenseRequest.seriesContentId = invalid
    if seriesId <> "" then contextMatches = licenseRequest.seriesContentId = seriesId
    check_value(kind + " callback requests same identity, type and series", true, m.top.vodContentId = "same-title" and licenseRequest.operation = operation and licenseRequest.contentId = "same-title" and licenseRequest.columnId = columnId and contextMatches)
    check_value(kind + " retry uses fresh owners and revoked probe", true, m.vodGen > previous and not m.licTask.IsSameNode(oldLic) and not m.slbTask.IsSameNode(oldSlb) and m.probeTask = invalid and m.licTask.generation = m.vodGen)
    OnVodLicResp(VodPortalNotice(oldLic, { variants:[oldVariant], subs:[{lang:"spa", url:"old.srt"}], duration:90 }))
    OnVodSlbResp(VodPortalNotice(m.slbTask, route))
    check_value(kind + " old license cannot reopen media or publish choices", true, m.directCalls = 1 and m.video.content = invalid and m.vodVariants.Count() = 0 and m.vodSubs.Count() = 0)
    OnVodLicResp(VodPortalNotice(m.licTask, { variants:[newVariant], subs:[{lang:"spa", url:"new.srt"}], duration:92 }))
    check_value(kind + " new license selects only its route and captions", true, m.directCalls = 2 and m.vodVariants[0].mediaCode = "retried-license" and m.vodSubs[0].url = "new.srt")
    ' Registra la carencia actual; no es aceptación de reanudación.
    check_value(kind + " known limit: prior position is not handed to pending seek", 0, m.pendingVodSeek)
end sub
