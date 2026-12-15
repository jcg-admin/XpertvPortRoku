' Inicializa únicamente el estado que RunProxy prepara antes de leer la red.
sub ResetManifestState()
    m.segKeys = []
    m.segBlk = {}
    m.idxOf = {}
    m.discBefore = {}
    m.discNext = 0
    m.emitDiscSeq = false
    m.segmentOrigin = ""
    m.lastSourceSeq = -1
    m.lastSourceDisc = -1
    m.hiNum = -1.0
    m.nextIdx = 0
    m.headerTpl = ""
end sub

sub Main()
    m.failures = 0
    ResetManifestState()
    nl = Chr(10)
    origin = "http://example.invalid/live.m3u8"
    head = "#EXTM3U" + nl + "#EXT-X-TARGETDURATION:4" + nl
    first = head + "#EXT-X-MEDIA-SEQUENCE:10" + nl + "#EXTINF:4," + nl + "segment_10.ts" + nl + "#EXTINF:4," + nl + "segment_11.ts" + nl
    IngestManifest(first, origin)
    AssertEqual("HLS initial segments", 2, m.segKeys.Count())
    AssertEqual("HLS initial sequence", 11, m.lastSourceSeq)
    AssertEqual("HLS local sequence", 0, m.idxOf["0"])
    IngestManifest(first, origin)
    AssertEqual("HLS replay does not append", 2, m.segKeys.Count())
    stale = "#EXTM3U" + nl + "#EXT-X-TARGETDURATION:99" + nl + "#EXT-X-MEDIA-SEQUENCE:9" + nl + "segment_9.ts" + nl
    IngestManifest(stale, origin)
    AssertEqual("HLS stale header preserved", head, m.headerTpl)
    AssertEqual("HLS stale sequence preserved", 11, m.lastSourceSeq)
    nextManifest = head + "#EXT-X-MEDIA-SEQUENCE:13" + nl + "#EXTINF:4," + nl + "segment_13.ts" + nl
    IngestManifest(nextManifest, origin)
    AssertEqual("HLS gap appends one segment", 3, m.segKeys.Count())
    AssertEqual("HLS gap marks discontinuity", true, Instr(1, m.segBlk["2"], "#EXT-X-DISCONTINUITY") = 1)
    AssertEqual("HLS discontinuity count", 1, m.discNext)
    IngestManifest(first, "http://fallback.invalid/live.m3u8")
    AssertEqual("HLS fallback keeps local sequence", 5, m.nextIdx)
    AssertEqual("HLS fallback marks discontinuity", true, Instr(1, m.segBlk["3"], "#EXT-X-DISCONTINUITY") = 1)
    AssertEqual("HLS fallback count", 2, m.discNext)
    print "FAILURES="; m.failures.ToStr()
end sub

sub AssertEqual(name as String, expected as Dynamic, actual as Dynamic)
    if expected = actual
        print "PASS " + name
    else
        m.failures = m.failures + 1
        print "FAIL " + name
    end if
end sub
