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
    check_value("Express 3900 rejects declared UHD with identified HEVC", true, Hardware_VariantSupported({model:"3900RW"}, "H.265/HEVC", 2160) = false)
    check_value("Express 3930 rejects declared UHD with identified AVC", true, Hardware_VariantSupported({modelNumber:"3930RW"}, "H.264/AVC", 2160) = false)
    check_value("Unidentified codec on Express at declared UHD remains unknown", true, Hardware_VariantSupported({model:"3900RW"}, "", 2160) = invalid)
    check_value("Unidentified model and missing codec remain unknown", true, Hardware_VariantSupported({}, "", 2160) = invalid)
    if CheckHevcConflict()
        hevc = "H.265/HEVC"
        contradictory = {hevc:false,hevcMain1080:true,hevcMain10At1080:true,hevcMain4k:true,hevcMain10:true}
        check_value("Contradictory HEVC HD probes do not prove capability", invalid, Hardware_VariantSupported(contradictory, hevc, 1080))
        check_value("Contradictory HEVC UHD probes do not prove capability", invalid, Hardware_VariantSupported(contradictory, hevc, 2160))
        check_value("Contradictory UHD evidence cannot promote the larger rendition", true, ScoreVariant(hevc,1080,contradictory) < ScoreVariant(hevc,2160,contradictory))
        check_value("Consistent positive specific HEVC answers remain eligible", true, Hardware_VariantSupported({hevcMain4k:true,hevcMain10:true}, hevc, 2160))
        check_value("Consistent rejected HEVC answers remain rejected", false, Hardware_VariantSupported({hevc:false,hevcMain4k:false,hevcMain10:false}, hevc, 2160))
        check_value("Unrelated declared codec does not inherit HEVC uncertainty", true, Hardware_VariantSupported({avc:true,hevc:false,hevcMain4k:true,hevcMain10:true}, "H.264/AVC", 1080))
    end if
    if CheckHevcLevelEvidence()
        hevc = "H.265/HEVC"
        hd = {hevc:true,hevcMain1080:false,hevcMain10At1080:false}
        uhd = {hevc:true,hevcMain4k:false,hevcMain10:false}
        check_value("Rejected HD level probes do not deny every HEVC HD source", invalid, Hardware_VariantSupported(hd,hevc,1080))
        check_value("Rejected UHD level probes do not deny every HEVC UHD source", invalid, Hardware_VariantSupported(uhd,hevc,2160))
        check_value("Absent family evidence and rejected HD probes remain unknown", invalid, Hardware_VariantSupported({hevcMain1080:false,hevcMain10At1080:false},hevc,1080))
        check_value("Absent family evidence and rejected UHD probes remain unknown", invalid, Hardware_VariantSupported({hevcMain4k:false,hevcMain10:false},hevc,2160))
        check_value("General denial and rejected exact probes still deny the variant", false, Hardware_VariantSupported({hevc:false,hevcMain1080:false,hevcMain10At1080:false},hevc,1080))
        check_value("Documented Express resolution limit still denies UHD", false, Hardware_VariantSupported({model:"3900RW",hevc:true,hevcMain4k:false,hevcMain10:false},hevc,2160))
    end if
    print "FAILURES=";m.failures
end sub
