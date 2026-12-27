function ProbeOp(k as Object, operation as String, args as Object) as Object
    return m.response
end function

function ProbeVariantBytes(k as Object, cdns as Object, mediaCode as String, license as String, videoFmt as String) as String
    m.probes.push(mediaCode + ":" + videoFmt)
    if m.probeResults = invalid then return ""
    return m.probeResults[videoFmt]
end function

sub Main()
    m.failures = 0
    m.probes = []
    first = {contentId:"same", licenseList:[{license:"fixture"}], videoFormat:"ts", encodeFormat:"hevc"}
    second = {contentId:"same", licenseList:[{license:"fixture"}], videoFormat:"mp4", encodeFormat:"h264"}
    m.response = {episodeList:[{totalMovieList:[{movieList:[first,second]}]}]}
    codec = ProbeSingleItem({}, [], {contentId:"item", columnId:1, seriesContentId:"", isSeries:false})
    check_value("Distinct variant metadata survives repeated media identity", "H.264/AVC", codec)
    m.probes = []
    m.probeResults = {ts:"", mp4:"H.264/AVC"}
    unknownTs = {contentId:"same", licenseList:[{license:"fixture"}], videoFormat:"ts"}
    unknownMp4 = {contentId:"same", licenseList:[{license:"fixture"}], videoFormat:"mp4"}
    m.response = {episodeList:[{totalMovieList:[{movieList:[unknownTs,unknownTs,unknownMp4]}]}]}
    codec = ProbeSingleItem({}, [], {contentId:"item", columnId:1, seriesContentId:"", isSeries:false})
    check_value("Identical byte probe is deduplicated but another format is sampled", "same:ts|same:mp4", m.probes.Join("|"))
    check_value("AVC found only by probing the second format", "H.264/AVC", codec)
    m.probes = []
    m.probeResults = {ts:"", mp4:""}
    codec = ProbeSingleItem({}, [], {contentId:"item", columnId:1, seriesContentId:"", isSeries:false})
    check_value("Inconclusive byte observations leave the codec unknown", "", codec)
    print "FAILURES="; m.failures
end sub
