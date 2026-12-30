function MissingVodMenuNode(identifier as String) as Dynamic
    return invalid
end function
function WatchVodMenuTask(field as String, callback as String) as Boolean
    m.subscriptions.Push(field)
    return true
end function
function Api_OpTask(operation as String, arguments as Object) as Object
    t = VodPortalTask(operation + ":" + m.requested.Count().ToStr())
    t.ObserveField = WatchVodMenuTask
    t.subscriptions = []
    m.requested.Push({ operation:operation, contentId:arguments.contentId,
        seriesContentId:arguments.seriesContentId, columnId:arguments.columnId })
    return t
end function
sub RetireProxyForVod()
end sub
sub ClosePlayerMenu()
end sub
sub ClearPlaybackError()
end sub
sub ApplyVodCoverUrls(value as Dynamic)
end sub
sub SelectFixtureVodTitle(contentId as String)
    m.top.vodContentId = contentId
    OnVodContentSet(VodPortalNotice(invalid, contentId))
end sub
sub CharacterizeNewVodTitle()
    StartMenuFixture()
    m.requested = []
    m.top.FindNode = MissingVodMenuNode
    for each key in ["liveOsd", "osdTitle", "osdCategory", "osdProgram", "osdChNumber", "osdLogo", "liveBadge", "liveBadgeLbl", "directoBadge", "directoLbl", "progressFill"]
        m[key] = {}
    end for
    old = Variant("H.264/AVC")
    old.mediaCode = "old-variant"
    wrongCaption = { lang:"spa", url:"old.srt" }
    wanted = Variant("H.264/AVC")
    wanted.mediaCode = "new-variant"
    alternate = Variant("H.264/AVC")
    alternate.mediaCode = "alternate-variant"
    newCaption = { lang:"eng", url:"new.srt" }
    SelectFixtureVodTitle("title-without-routes")
    firstGeneration = m.vodGen
    oldLic = m.licTask
    OnVodLicResp(VodPortalNotice(oldLic, { variants:[old], subs:[wrongCaption], duration:111 }))
    OnVodSlbResp(VodPortalNotice(m.slbTask, { cdn_list:[] }))
    check_value("No usable CDN is terminal without a play route", true, m.top.state = "error" and m.directCalls = 0)
    check_value("Terminal title publishes no quality, caption or duration", true, GetQualityChoices()[0].kind = "none" and GetSubChoices().Count() = 1 and m.vodDuration = 0)
    SelectFixtureVodTitle("new-title")
    check_value("Explicit new title requests its own license generation", true, m.vodGen = firstGeneration + 1 and m.licTask.generation = m.vodGen and m.requested[3].operation = "playVod" and m.requested[3].contentId = "new-title" and m.licTask.subscriptions.Count() = 2)
    OnVodLicResp(VodPortalNotice(oldLic, { variants:[old], subs:[wrongCaption], duration:111 }))
    OnVodSlbResp(VodPortalNotice(m.slbTask, { cdn_list:[{ tag:"vod", main_addr:"source.invalid", url_list:[{ url:"fixture-cdn", tag:"free" }] }] }))
    check_value("Valid new CDN and old license cannot publish options", true, m.directCalls = 0 and GetQualityChoices()[0].kind = "none" and GetSubChoices().Count() = 1)
    OnVodLicResp(VodPortalNotice(m.licTask, { variants:[wanted, alternate], subs:[newCaption], duration:92 }))
    check_value("New title publishes only its own variants and captions", true, m.directCalls = 1 and m.vodVariants[0].mediaCode = "new-variant" and m.vodSubs.Count() = 1 and m.vodSubs[0].url = "new.srt" and m.vodDuration = 92)
    target = 0
    for i = 0 to m.vodVariants.Count() - 1
        if m.vodVariants[i].mediaCode = "alternate-variant" then target = i : exit for
    end for
    oldIndex = m.vodVariantIdx
    ApplyAudioChoice({ kind:"variant", varIdx:target, label:"fixture" })
    check_value("Audio picks cannot open another rendition of the new title", true, m.directCalls = 1 and m.top.vodContentId = "new-title" and not m.manualAudioSet and m.vodVariantIdx = oldIndex)
end sub

sub RetireVodDetailPoster()
end sub
