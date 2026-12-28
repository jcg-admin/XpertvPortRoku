function ReadVideoBridgeHost() as String
    return m.bridgeHost
end function

function VodAudioPenalty(audio as String) as Integer
    return 0
end function

function ScoreVariant(codecName as String, height as Integer, hardware as Object) as Integer
    return VodVariantScore({codec:codecName, height:height}, hardware, 0)
end function

sub Main()
    m.failures = 0
    noUhd = {avc:true, hevc:true, hevcMain4k:false}
    withUhd = {avc:true, hevc:true, hevcMain4k:true, hevcMain10:true}
    m.bridgeHost = ""
    check_value("HEVC support cannot promote 4K AVC", true, ScoreVariant("H.264/AVC", 1080, withUhd) < ScoreVariant("H.264/AVC", 2160, withUhd))
    check_value("Codec support without a 4K profile favors 1080p HEVC", true, ScoreVariant("H.265/HEVC", 1080, noUhd) < ScoreVariant("H.265/HEVC", 2160, noUhd))
    check_value("An accepted 4K HEVC profile preserves the UHD preference", true, ScoreVariant("H.265/HEVC", 2160, withUhd) < ScoreVariant("H.265/HEVC", 1080, withUhd))
    unknownWithout = ScoreVariant("H.265/HEVC", 1080, {})
    deniedWithout = ScoreVariant("H.265/HEVC", 1080, {hevc:false})
    m.bridgeHost = "helper.invalid"
    check_value("An optional host does not change the unknown native score", unknownWithout, ScoreVariant("H.265/HEVC", 1080, {}))
    check_value("An optional host does not change the rejected native score", deniedWithout, ScoreVariant("H.265/HEVC", 1080, {hevc:false}))
    check_value("Unknown decode evidence still ranks before rejection", true, unknownWithout < deniedWithout)
    print "FAILURES=";m.failures
end sub
