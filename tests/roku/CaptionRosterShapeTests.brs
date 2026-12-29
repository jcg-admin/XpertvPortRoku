function LangName(code as String) as String
    return code
end function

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
    print "FAILURES="; m.failures.ToStr()
end sub
