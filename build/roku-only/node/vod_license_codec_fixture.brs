sub SetPlaybackUiState(state as String)
end sub
function Movie(id as String, codec as String, container as String) as Object
    return {contentId:id,videoCodec:codec,videoFormat:container,quality:"720p",duration:12,
            licenseList:[{license:"synthetic"}]}
end function
sub Main()
    m.failures = 0
    unknownGroup = {videoCodec:"HEVC",audioInfo:"spa",movieList:[Movie("unknown","","mp4")]}
    explicit = Movie("avc","avc1","ts")
    knownGroup = {videoCodec:"HEVC",movieList:[explicit,explicit,Movie("hevc","HEVC","mp4")]}
    ep = {videoCodec:"HEVC",totalMovieList:[unknownGroup,knownGroup,{movieList:[Movie("episode","","ts")]}]}
    lic = ExtractVodLicense({episodeList:[ep]})
    check_value("Group HEVC is not variant evidence", "", lic.variants[0].codec)
    check_value("Episode HEVC is not variant evidence", "", lic.variants[3].codec)
    check_value("Explicit AVC overrides parent HEVC", "H.264/AVC", lic.variants[1].codec)
    check_value("Explicit HEVC remains evidence", "H.265/HEVC", lic.variants[2].codec)
    check_value("Provider variant duplicates are coalesced", 4, lic.variants.Count())
    check_value("Dimensions audio and container survive", "720|spa|mp4", lic.variants[0].height.ToStr()+"|"+lic.variants[0].audioInfo+"|"+lic.variants[0].videoFormat)
    RouteCase("known AVC", false, "bridge.invalid", [lic.variants[1]], "H.264/AVC", 1, 0)
    m.vodLicense = { variants:[lic.variants[0]], subs:[], duration:0 }
    m.slbDataVod = {}
    m.vodVariants = [lic.variants[0]]
    m.hardwareInfo = {avc:true,hevc:false}
    m.host = ""
    m.top = {}
    m.directCalls = 0
    m.bridgeCalls = 0
    TryStartVod()
    check_value("Unclassified playable candidate is not suppressed", 1, m.directCalls)
    if CheckConflictingVariantMetadata()
        conflicted = Movie("conflicted", "avc1", "mp4")
        conflicted.encodeFormat = "HEVC"
        consistent = Movie("consistent", "avc1", "mp4")
        consistent.encodeFormat = "H.264"
        mixed = ExtractVodLicense({episodeList:[{totalMovieList:[{movieList:[conflicted,consistent]}]}]})
        check_value("Conflicting direct variant codec hints do not label the source as HEVC", "", mixed.variants[0].codec)
        check_value("Matching codec hints retain their H.264 label", "H.264/AVC", mixed.variants[1].codec)
        m.vodLicense = {variants:[mixed.variants[0]], subs:[], duration:12}
        m.slbDataVod = {}
        m.hardwareInfo = {avc:true,hevc:false}
        m.host = ""
        m.top = {}
        m.directCalls = 0
        m.bridgeCalls = 0
        TryStartVod()
        check_value("An AVC-only model preserves a direct attempt for uncertain variant metadata", true, m.directCalls = 1 and m.bridgeCalls = 0 and m.vodVariants[0].format = "mp4")
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
