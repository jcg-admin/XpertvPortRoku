function BuildManifestWindow(segmentKeys as Object, indexes as Object, blocks as Object, discontinuities as Object, header as String, emitDiscontinuitySequence as Boolean, windowSize as Integer) as Object
    n = segmentKeys.Count()
    if n = 0
        return { body: "", sequence: -1, count: 0 }
    end if
    startI = n - windowSize
    if startI < 0 then startI = 0
    firstKey = segmentKeys[startI]
    seqBase = indexes[firstKey]
    out = header
    out = out + "#EXT-X-MEDIA-SEQUENCE:" + seqBase.ToStr() + Chr(10)
    if emitDiscontinuitySequence
        out = out + "#EXT-X-DISCONTINUITY-SEQUENCE:" + discontinuities[firstKey].ToStr() + Chr(10)
    end if
    for i = startI to n - 1
        out = out + blocks[segmentKeys[i]]
    end for
    return { body: out, sequence: seqBase, count: n - startI }
end function
