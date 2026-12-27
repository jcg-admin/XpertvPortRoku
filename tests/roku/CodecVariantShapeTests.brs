function ProbeOp(k as Object, operation as String, args as Object) as Object
    return m.response
end function

function ProbeVariantBytes(k as Object, cdns as Object, mediaCode as String, license as String, videoFmt as String) as String
    m.probes.push(mediaCode + ":" + videoFmt)
    return m.probeResult
end function

sub Main()
    m.failures = 0
    m.probes = []
    valid = {contentId:"fixture", licenseList:[{license:"fixture-value"}], encodeFormat:"h264"}
    m.response = {episodeList:[{totalMovieList:[{movieList:17},{movieList:[true,valid]}]}]}
    result = ProbeSingleItem({}, [], {contentId:"item",columnId:1,isSeries:false})
    check_value("Malformed sibling does not hide a valid AVC variant", "H.264/AVC", result)
    print "FAILURES="; m.failures
end sub
