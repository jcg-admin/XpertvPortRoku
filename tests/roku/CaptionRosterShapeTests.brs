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
    if CheckCaptionRestore() then CheckCaptionLanguageRestore()
    if CheckCaptionRemember() then CheckCaptionRememberedRequest()
    if CheckCaptionRegionalRestore() then CheckRegionalCaptionPreference()
    if CheckCaptionOverride() then CheckNativeCaptionOverride()
    if CheckCaptionRosterConfirmation() then CheckNativeCaptionRosterConfirmation()
    if CheckSameLanguageCaptions() then CheckEqualLanguageCaptions()
    if CheckRendererRetirement() then CheckRetiredCaptionRenderer()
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

sub CheckCaptionLanguageRestore()
    m.menuOpen = false
    m.vodGen = 9
    m.audioMenuPlaybackSerial = 10
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodSourceInstalled = true
    m.subLangIdx = -1
    m.nativeSubTrack = "old-eng"
    m.video = {identity:"current",IsSameNode:SameCaptionVideo,playbackNoticeEpoch:10,content:{},HasField:CaptionFixtureHasField,
        subtitleTrack:"old-eng",currentSubtitleTrack:"old-eng",globalCaptionMode:"On",
        availableSubtitleTracks:[{Track:"old-eng",Language:"eng"}]}
    m.currentSubtitleTrackHasNoticeEpoch = true
    m.globalCaptionModeHasNoticeEpoch = true
    m.availableSubtitleTracksHasNoticeEpoch = true
    m.nativeCaptionPreference = {generation:9,contentId:"title",seriesId:"series",attempt:10,trackId:"old-eng",language:"eng",confirmed:false}
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","old-eng",10))
    check_value("Owned effective caption confirms selected language even with menu closed", true, m.nativeCaptionPreference.confirmed)
    m.nativeCaptionPreference.confirmed = true
    m.audioMenuPlaybackSerial = 11
    m.video.playbackNoticeEpoch = 11
    m.video.globalCaptionMode = "When mute"
    m.video.subtitleTrack = "new-spa"
    m.video.currentSubtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"new-spa",Language:"spa"},{Track:"new-eng",Language:"eng"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",11))
    check_value("Confirmed caption is restored on successor without changing conditional mode", true, m.video.subtitleTrack = "new-eng" and m.video.globalCaptionMode = "When mute")
    m.audioMenuPlaybackSerial = 12
    m.video.playbackNoticeEpoch = 12
    m.video.globalCaptionMode = "Off"
    m.video.subtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"later-eng",Language:"eng"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"globalCaptionMode","Off",12))
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",12))
    check_value("System Off revokes restoration without writing another track", true, m.video.globalCaptionMode = "Off" and m.video.subtitleTrack = "new-spa" and m.nativeCaptionPreference = invalid)
end sub

sub CheckCaptionRememberedRequest()
    m.video.globalCaptionMode = "On"
    m.video.currentSubtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"later-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]
    ApplySubChoice({kind:"native",trackId:"later-eng",label:"Inglés"})
    check_value("Actual native request remembers language but remains unconfirmed", true, m.nativeCaptionPreference <> invalid and not m.nativeCaptionPreference.confirmed and m.video.subtitleTrack = "later-eng")
    m.audioMenuPlaybackSerial = 13
    m.video.playbackNoticeEpoch = 13
    m.video.subtitleTrack = "spa"
    m.video.availableSubtitleTracks = [{Track:"eng-next",Language:"eng"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",13))
    check_value("Unconfirmed caption request cannot restore language to successor", "spa", m.video.subtitleTrack)
    m.video.currentSubtitleTrack = "eng-next"
    ApplySubChoice({kind:"native",trackId:"eng-next",label:"Inglés"})
    check_value("Already effective actual native choice remembers confirmed language", true, m.nativeCaptionPreference.confirmed and m.nativeCaptionPreference.language = "eng")
    m.audioMenuPlaybackSerial = 14
    m.video.playbackNoticeEpoch = 14
    m.video.subtitleTrack = "spa"
    m.video.availableSubtitleTracks = [{Track:"eng-a",Language:"eng"},{Track:"eng-b",Language:"eng"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",14))
    check_value("Two same-language native candidates do not restore by ordinal", "spa", m.video.subtitleTrack)
    m.video.availableSubtitleTracks = [{Track:"eng-c",Language:"eng"}]
    m.top.vodContentId = "other"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",14))
    check_value("Another title cannot restore native CC", "spa", m.video.subtitleTrack)
    ApplySubChoice({kind:"off",label:"Off"})
    check_value("Explicit Off drops remembered language and disables native captions", true, m.nativeCaptionPreference = invalid and m.video.globalCaptionMode = "Off")
    m.top.vodContentId = "title"
    m.video.availableSubtitleTracks = [{Track:"reused",Language:"eng"}]
    m.video.currentSubtitleTrack = "other"
    ApplySubChoice({kind:"native",trackId:"reused",label:"Inglés"})
    m.video.availableSubtitleTracks = [{Track:"reused",Language:"spa"}]
    m.video.currentSubtitleTrack = "reused"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","reused",14))
    check_value("Reused caption ID with changed language cannot confirm old request", false, m.nativeCaptionPreference.confirmed)
end sub

sub CheckNativeCaptionOverride()
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod" : m.vodPlaybackState = "PLAYBACK_PLAYING" : m.vodSourceInstalled = true
    m.vodGen = 9 : m.audioMenuPlaybackSerial = 20
    m.subLangIdx = -1 : m.menuOpen = false
    m.currentSubtitleTrackHasNoticeEpoch = true : m.availableSubtitleTracksHasNoticeEpoch = true
    m.video = {identity:"current",IsSameNode:SameCaptionVideo,HasField:CaptionFixtureHasField,
        content:{},playbackNoticeEpoch:20,globalCaptionMode:"When mute",subtitleTrack:"eng",currentSubtitleTrack:"eng",
        availableSubtitleTracks:[{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]}
    m.nativeSubTrack = "eng"
    RememberNativeCaptionRequest("eng")
    m.video.currentSubtitleTrack = "spa"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","spa",20))
    check_value("Caption fallback mismatch does not discard manually confirmed language", true, m.nativeCaptionPreference <> invalid and m.nativeCaptionPreference.confirmed)
    m.video.subtitleTrack = "spa"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","spa",19))
    check_value("Retired epoch cannot revoke current caption preference", true, m.nativeCaptionPreference <> invalid)
    m.video.availableSubtitleTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"},{Track:"spa",Language:"por"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","spa",20))
    check_value("Ambiguous requested ID cannot revoke caption preference", true, m.nativeCaptionPreference <> invalid)
    m.video.availableSubtitleTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","spa",20))
    check_value("New matching requested and effective caption revokes app ownership", true, m.nativeCaptionPreference = invalid and m.nativeSubTrack = "")
    m.audioMenuPlaybackSerial = 21 : m.video.playbackNoticeEpoch = 21
    m.video.subtitleTrack = "new-spa" : m.video.currentSubtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"new-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",21))
    check_value("Superseded caption preference cannot overwrite next owned source or mode", true, m.video.subtitleTrack = "new-spa" and m.video.globalCaptionMode = "When mute")
end sub

sub CheckNativeCaptionRosterConfirmation()
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod" : m.vodPlaybackState = "PLAYBACK_PLAYING" : m.vodSourceInstalled = true
    m.vodGen = 9 : m.audioMenuPlaybackSerial = 30
    m.subLangIdx = -1 : m.menuOpen = false
    m.currentSubtitleTrackHasNoticeEpoch = true : m.availableSubtitleTracksHasNoticeEpoch = true
    m.video = {identity:"current",IsSameNode:SameCaptionVideo,HasField:CaptionFixtureHasField,
        content:{},playbackNoticeEpoch:30,globalCaptionMode:"On",subtitleTrack:"old-spa",currentSubtitleTrack:"old-spa",
        availableSubtitleTracks:[{Track:"old-eng",Language:"eng"},{Track:"old-spa",Language:"spa"}]}
    ApplySubChoice({kind:"native",trackId:"old-eng",label:"Inglés"})
    m.video.availableSubtitleTracks = []
    m.video.currentSubtitleTrack = "old-eng"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","old-eng",30))
    check_value("An effective caption ID without its language roster cannot confirm", false, m.nativeCaptionPreference.confirmed)

    m.video.availableSubtitleTracks = [{Track:"old-eng",Language:"eng"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",29))
    check_value("Retired caption roster cannot confirm the pending language", false, m.nativeCaptionPreference.confirmed)
    m.availableSubtitleTracksHasNoticeEpoch = false
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("A caption roster without epoch cannot confirm pending language", false, m.nativeCaptionPreference.confirmed)
    m.availableSubtitleTracksHasNoticeEpoch = true
    m.video.availableSubtitleTracks = [{Track:"old-eng",Language:"eng"},{Track:"old-eng",Language:"spa"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("Ambiguous caption ID cannot confirm pending language", false, m.nativeCaptionPreference.confirmed)
    m.video.availableSubtitleTracks = [{Track:"old-eng",Language:"spa"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("Changed caption language cannot confirm the pending request", false, m.nativeCaptionPreference.confirmed)
    m.video.availableSubtitleTracks = [{Track:"old-eng",Language:"eng"}]
    m.top.vodContentId = "other"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("Another title cannot confirm the pending caption language", false, m.nativeCaptionPreference.confirmed)
    m.top.vodContentId = "title"
    m.video.subtitleTrack = "superseding-track"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("A superseded caption request cannot be confirmed by a late roster", false, m.nativeCaptionPreference.confirmed)
    m.video.subtitleTrack = "old-eng"
    m.video.globalCaptionMode = "Off"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("System Off before its notice cannot confirm the pending caption", false, m.nativeCaptionPreference.confirmed)
    m.video.globalCaptionMode = "Instant replay"
    m.subLangIdx = 0
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("An external overlay cannot confirm the pending native caption", false, m.nativeCaptionPreference.confirmed)

    m.subLangIdx = -1
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",30))
    check_value("Owned late caption roster confirms the effective ID and language", true, m.nativeCaptionPreference.confirmed)
    m.audioMenuPlaybackSerial = 31 : m.video.playbackNoticeEpoch = 31
    m.video.subtitleTrack = "new-spa" : m.video.currentSubtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"new-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",31))
    check_value("Confirmed caption is restored without changing conditional mode", true, m.video.subtitleTrack = "new-eng" and m.video.globalCaptionMode = "Instant replay")
    m.video.subtitleTrack = "new-spa"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",31))
    check_value("Repeated successor caption roster does not request another track", "new-spa", m.video.subtitleTrack)
    if CheckOvertakenCaption() then CheckOvertakenCaptionRequest()
end sub

sub CheckEqualLanguageCaptions()
    m.vodSubs = []
    m.subLangIdx = -1
    m.nativeSubTrack = "cc-b"
    m.video.globalCaptionMode = "On"
    m.video.currentSubtitleTrack = "cc-b"
    m.video.availableSubtitleTracks = [{Track:"cc-a",Language:"es"},{Track:"cc-b",Language:"es"}]
    picks = GetSubChoices()
    check_value("Same language caption identities stay independent", true, picks.Count() = 3 and picks[1].trackId = "cc-a" and picks[2].trackId = "cc-b" and not picks[1].active and picks[2].active)
    check_value("Equal native caption labels are visually distinguishable", true, picks[1].label = "es (CC) · Pista 1" and picks[2].label = "es (CC) · Pista 2")
end sub


sub CheckRegionalCaptionPreference()
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod" : m.vodPlaybackState = "PLAYBACK_PLAYING" : m.vodSourceInstalled = true
    m.vodGen = 9 : m.audioMenuPlaybackSerial = 30
    m.subLangIdx = -1 : m.menuOpen = false
    m.currentSubtitleTrackHasNoticeEpoch = true : m.availableSubtitleTracksHasNoticeEpoch = true
    m.video = {identity:"current",IsSameNode:SameCaptionVideo,HasField:CaptionFixtureHasField,
        content:{},playbackNoticeEpoch:30,globalCaptionMode:"When mute",subtitleTrack:"old",currentSubtitleTrack:"old",
        availableSubtitleTracks:[{Track:"old",Language:"es-MX"}]}
    RememberNativeCaptionRequest("old")
    m.audioMenuPlaybackSerial = 31
    m.video.playbackNoticeEpoch = 31
    m.video.subtitleTrack = "default"
    m.video.currentSubtitleTrack = "default"
    m.video.availableSubtitleTracks = [{Track:"regional",Language:"spa-MX"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",31))
    check_value("Equivalent regional caption aliases restore only the requested track", "regional", m.video.subtitleTrack)
    check_value("Restoration preserves effective track and conditional mode", true, m.video.currentSubtitleTrack = "default" and m.video.globalCaptionMode = "When mute")
    m.audioMenuPlaybackSerial = 32
    m.video.playbackNoticeEpoch = 32
    m.video.subtitleTrack = "default"
    m.video.availableSubtitleTracks = [{Track:"other",Language:"spa-ES"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",32))
    check_value("Caption restoration preserves regional identity", "default", m.video.subtitleTrack)
    m.audioMenuPlaybackSerial = 33
    m.video.playbackNoticeEpoch = 33
    m.video.availableSubtitleTracks = [{Track:"first",Language:"es-MX"},{Track:"second",Language:"spa-MX"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",33))
    check_value("Equivalent caption language candidates are ambiguous", "default", m.video.subtitleTrack)
end sub

sub CheckOvertakenCaptionRequest()
    m.audioMenuPlaybackSerial = 40
    m.video.playbackNoticeEpoch = 40
    m.video.globalCaptionMode = "On"
    m.video.subtitleTrack = "spa"
    m.video.currentSubtitleTrack = "spa"
    m.video.availableSubtitleTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]
    ApplySubChoice({kind:"native",trackId:"eng",label:"Inglés"})
    m.video.subtitleTrack = "spa"
    m.video.currentSubtitleTrack = "eng"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","eng",40))
    check_value("Late effective notice cannot confirm an overtaken caption", false, m.nativeCaptionPreference.confirmed)
    m.audioMenuPlaybackSerial = 41
    m.video.playbackNoticeEpoch = 41
    m.video.subtitleTrack = "new-spa"
    m.video.currentSubtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"new-spa",Language:"spa"},{Track:"new-eng",Language:"eng"}]
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",41))
    check_value("Overtaken caption cannot override successor", "new-spa", m.video.subtitleTrack)
    ApplySubChoice({kind:"native",trackId:"new-eng",label:"Inglés"})
    m.video.currentSubtitleTrack = "new-eng"
    m.video.globalCaptionMode = "Off"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","new-eng",41))
    check_value("System Off before its notice cannot confirm effective caption", false,m.nativeCaptionPreference.confirmed)
    m.video.globalCaptionMode = "On"
    m.subLangIdx = 0
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","new-eng",41))
    check_value("External overlay cannot confirm effective native caption", false,m.nativeCaptionPreference.confirmed)
    m.subLangIdx = -1
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","new-eng",40))
    check_value("Retired effective caption cannot confirm the new request", false,m.nativeCaptionPreference.confirmed)
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","new-eng",41))
    check_value("Matching enabled current caption confirms preference", true,m.nativeCaptionPreference.confirmed)
end sub


sub CheckRetiredCaptionRenderer()
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod" : m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodSourceInstalled = true : m.vodIgnoreTerminal = false
    m.vodGen = 9 : m.audioMenuPlaybackSerial = 50
    m.subLangIdx = -1 : m.menuOpen = true : m.menuRefreshes = 0
    m.currentSubtitleTrackHasNoticeEpoch = true : m.availableSubtitleTracksHasNoticeEpoch = true
    m.video = {identity:"current",IsSameNode:SameCaptionVideo,HasField:CaptionFixtureHasField,
        content:{},playbackNoticeEpoch:50,globalCaptionMode:"On",subtitleTrack:"eng",currentSubtitleTrack:"eng",
        state:"error",availableSubtitleTracks:[{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]}
    m.nativeCaptionPreference = {generation:9,contentId:"title",seriesId:"series",attempt:50,trackId:"eng",language:"eng",confirmed:false}
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"currentSubtitleTrack","eng",50))
    check_value("Renderer error before terminal notice cannot confirm captions", false, m.nativeCaptionPreference.confirmed)
    check_value("Renderer error cannot refresh the caption menu", 0, m.menuRefreshes)

    m.nativeCaptionPreference.confirmed = true
    m.audioMenuPlaybackSerial = 51 : m.video.playbackNoticeEpoch = 51
    m.video.subtitleTrack = "new-spa" : m.video.currentSubtitleTrack = "new-spa"
    m.video.availableSubtitleTracks = [{Track:"new-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]
    m.video.state = "stopped"
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",51))
    check_value("Stopped renderer cannot restore a prior caption choice", true, m.video.subtitleTrack = "new-spa" and m.nativeCaptionPreference.attempt = 50)
    check_value("Stopped renderer offers no native or external caption rows", 1, GetSubChoices().Count())

    m.video.state = "finished"
    m.vodPlaybackState = "PLAYBACK_STARTING"
    m.captionOffCalls = 0
    m.video.subtitleTrack = "new-spa"
    ApplySubChoice({kind:"native",trackId:"new-eng",label:"Inglés"})
    check_value("Finished renderer before controller transition rejects native choice", true, m.video.subtitleTrack = "new-spa" and m.captionOffCalls = 0)
    ApplySubChoice({kind:"off",label:"Off"})
    check_value("Retired renderer cannot turn off the global system caption mode", "On", m.video.globalCaptionMode)

    ' Un renderer sucesor activo sí puede restaurar y aceptar preferencias.
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video.state = "buffering"
    m.audioMenuPlaybackSerial = 52 : m.video.playbackNoticeEpoch = 52
    m.video.globalCaptionMode = "When mute"
    m.nativeCaptionPreference = {generation:9,contentId:"title",seriesId:"series",attempt:50,trackId:"eng",language:"eng",confirmed:true}
    OnCaptionProjectionChanged(MakeCaptionNotice(m.video,"availableSubtitleTracks","",52))
    check_value("Successor buffering renderer restores confirmed choice without changing mode", true, m.video.subtitleTrack = "new-eng" and m.video.globalCaptionMode = "When mute")
    m.video.state = "paused"
    ApplySubChoice({kind:"native",trackId:"new-spa",label:"Español"})
    check_value("Paused renderer still accepts an explicit native choice", "new-spa", m.video.subtitleTrack)
    m.video.state = "playing"
    ApplySubChoice({kind:"off",label:"Off"})
    check_value("Active renderer still accepts an explicit Off choice", true, m.video.globalCaptionMode = "Off" and m.nativeCaptionPreference = invalid)
end sub
