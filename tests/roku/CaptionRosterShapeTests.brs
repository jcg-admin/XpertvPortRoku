function LangName(code as String) as String
    return code
end function

function CaptionFixtureHasField(field as String) as Boolean
    return field = "subtitleTrack" or field = "globalCaptionMode"
end function

sub SubOff()
    m.captionOffCalls += 1
end sub

sub FlashAV(message as String)
    m.captionMessage = message
end sub

sub Main()
    m.failures = 0
    m.subLangIdx = -1
    m.nativeSubTrack = "es-captions"
    m.osdMode = "vod"
    m.probeTask = invalid
    m.bridgeTask = invalid
    m.vodSubs = []
    m.video = { currentSubtitleTrack: "es-captions", availableSubtitleTracks: [invalid, "no track", { TrackName: { Id: "not a string" } }, { Track: "es-captions", Language: "es" }] }
    picks = GetSubChoices()
    check_value("Incomplete native items do not hide a valid track", 2, picks.Count())
    check_value("A valid native track remains selected", true, picks[1].active)
    check_value("A valid native identity is preserved", "es-captions", picks[1].trackId)
    m.vodSubs = [invalid, {url:[]}, {url:""}, {url:"https://synthetic.invalid/captions.srt",lang:"es"}]
    m.subLangIdx = 3
    m.video.availableSubtitleTracks = [{ Track: "fr-captions", Name: {} }]
    picks = GetSubChoices()
    check_value("Invalid external sources create no menu rows", 3, picks.Count())
    check_value("External selection keeps its original roster index", 3, picks[1].idx)
    check_value("Valid roster order keeps external before native", "fr-captions", picks[2].trackId)
    m.vodSubs = {}
    m.video.availableSubtitleTracks = "unknown"
    picks = GetSubChoices()
    check_value("Unusable rosters keep the Off row", 1, picks.Count())
    m.subLangIdx = -1
    m.vodSubs = []
    m.nativeSubTrack = "requested"
    m.video.availableSubtitleTracks = [
        {TrackName:"ambiguous", Language:"es"},
        {Track:"ambiguous", Language:"en"},
        {TrackName:"requested", Language:"es"},
        {TrackName:"effective", Language:"en"}]
    m.video.currentSubtitleTrack = "effective"
    picks = GetSubChoices()
    check_value("Ambiguous native identity creates no row", 3, picks.Count())
    requestedActive = invalid
    effectiveActive = invalid
    for each pick in picks
        if pick.trackId = "requested" then requestedActive = pick.active
        if pick.trackId = "effective" then effectiveActive = pick.active
    end for
    check_value("Requested subtitle is not yet effective", false, requestedActive)
    check_value("Video-reported subtitle is marked effective", true, effectiveActive)
    m.video.HasField = CaptionFixtureHasField
    m.video.subtitleTrack = "effective"
    m.video.position = 125.0
    m.captionOffCalls = 0
    m.captionMessage = ""
    ApplySubChoice({kind:"native", trackId:"ambiguous", label:"Ambigua"})
    check_value("Duplicate native identity cannot replace a selected track", "effective", m.video.subtitleTrack)
    ApplySubChoice({kind:"native", trackId:"not-present", label:"Retirada"})
    check_value("Missing native identity cannot cancel subtitles", 0, m.captionOffCalls)
    ApplySubChoice({kind:"native", trackId:"requested", label:"Español"})
    check_value("Unambiguous native choice is sent to Video", "requested", m.video.subtitleTrack)
    check_value("Unconfirmed native choice is reported as requested", "Subtítulos solicitados: Español", m.captionMessage)
    check_value("Native caption selection leaves the playback position intact", 125.0, m.video.position)
    m.nativeSubTrack = ""
    m.video.globalCaptionMode = "On"
    m.video.currentSubtitleTrack = "effective"
    picks = GetSubChoices()
    check_value("System selected native track is active without local request", true, picks[2].active)
    check_value("System caption mode On does not report Off", false, picks[0].active)
    m.nativeSubTrack = "requested"
    m.video.globalCaptionMode = "Off"
    picks = GetSubChoices()
    check_value("System Off overrides a previous native selection", true, picks[0].active)
    check_value("Remembered native track is not displayed as active when disabled", false, picks[2].active)
    m.nativeSubTrack = ""
    m.video.globalCaptionMode = "Instant replay"
    picks = GetSubChoices()
    check_value("Conditional caption mode keeps the system track selected", true, picks[2].active)
    m.video.globalCaptionMode = "When mute"
    picks = GetSubChoices()
    check_value("Mute caption mode keeps the system track selected", true, picks[2].active)
    m.vodSubs = [{url:"https://synthetic.invalid/captions.srt",lang:"es"}]
    m.subLangIdx = 0
    m.nativeSubTrack = "requested"
    m.video.globalCaptionMode = "On"
    picks = GetSubChoices()
    check_value("External overlay keeps its own selection", true, picks[1].active)
    check_value("External overlay does not also mark a native track", false, picks[3].active)
    CheckCaptionProjectionNotices()
    print "FAILURES="; m.failures.ToStr()
end sub

sub RenderPlayerMenu()
    m.menuRefreshes++
    m.projected = GetSubChoices()
end sub

function SameCaptionVideo(other as Object) as Boolean
    return m.identity = other.identity
end function

function CaptionNoticeNode() as Object
    return m.src
end function
function CaptionNoticeField() as String
    return m.fieldName
end function
function CaptionNoticeData() as String
    return m.value
end function
function CaptionNoticeInfo() as Object
    return {playbackNoticeEpoch:m.epoch}
end function
function MakeCaptionNotice(node as Object, fieldName as String, value as String, epoch as Integer) as Object
    return {src:node, fieldName:fieldName, value:value, epoch:epoch,
        GetRoSGNode:CaptionNoticeNode, GetField:CaptionNoticeField,
        GetData:CaptionNoticeData, GetInfo:CaptionNoticeInfo}
end function

sub CheckCaptionProjectionNotices()
    m.menuOpen = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.subLangIdx = -1
    m.nativeSubTrack = ""
    m.vodSubs = []
    m.currentSubtitleTrackHasNoticeEpoch = true
    m.globalCaptionModeHasNoticeEpoch = true
    m.video = {identity:"current", IsSameNode:SameCaptionVideo, playbackNoticeEpoch:8,
        content:{}, currentSubtitleTrack:"spa", globalCaptionMode:"On",
        availableSubtitleTracks:[{Track:"eng"},{Track:"spa"}]}
    m.menuRefreshes = 0
    other = {identity:"old", IsSameNode:SameCaptionVideo}
    OnCaptionProjectionChanged(MakeCaptionNotice(other, "currentSubtitleTrack", "spa", 8))
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video, "currentSubtitleTrack", "spa", 7))
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video, "currentSubtitleTrack", "eng", 8))
    check_value("Retired epoch and superseded track cannot refresh captions", 0, m.menuRefreshes)
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video, "currentSubtitleTrack", "spa", 8))
    check_value("Current effective caption refreshes only its selected row", true, m.menuRefreshes = 1 and m.projected[2].active and not m.projected[1].active)
    m.video.globalCaptionMode = "Off"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video, "globalCaptionMode", "Off", 8))
    check_value("System Off refreshes caption selection without writing Video", true, m.menuRefreshes = 2 and m.projected[0].active and not m.projected[2].active)
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video, "globalCaptionMode", "Off", 8))
    check_value("Terminal notice cannot refresh captions", 2, m.menuRefreshes)
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.menuOpen = false
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video, "globalCaptionMode", "Off", 8))
    check_value("Closed menu remains unchanged", 2, m.menuRefreshes)
end sub
