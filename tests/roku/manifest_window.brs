' Estado de RunProxy justo antes de atender clientes. Sin orígenes de red.
sub reset_window()
    m.candUrls = []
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

sub check_origin_restart()
    reset_window()
    check_value("Empty response", "", AccumulateAndBuild())
    check_value("Empty sequence", -1, m.servedSeq)
    nl = Chr(10)
    prefix = "#EXTM3U" + nl + "#EXT-X-VERSION:3" + nl
    prefix = prefix + "#EXT-X-TARGETDURATION:1" + nl
    duration = "#EXTINF:1.000000," + nl
    ' Ventanas a92, b90 y b92 de inc-0008. a92 y b92 son idénticas.
    high = prefix + "#EXT-X-MEDIA-SEQUENCE:92" + nl
    high = high + duration + "s092.ts" + nl + duration + "s093.ts" + nl
    low = prefix + "#EXT-X-MEDIA-SEQUENCE:90" + nl
    low = low + duration + "s090.ts" + nl + duration + "s091.ts" + nl
    IngestManifest(high, m.origin)
    before = AccumulateAndBuild()
    IngestManifest(low, m.origin)
    check_value("Same origin rewind ignored", before, AccumulateAndBuild())
    IngestManifest(high, m.origin)
    check_value("Same bytes after rewind", 2, m.nextIdx)
    fallback = "http://fallback.invalid/live.m3u8"
    IngestManifest(low, fallback)
    IngestManifest(high, fallback)
    check_value("Replacement accepts lower epoch", 6, m.nextIdx)
    check_value("One boundary after replacement", 1, m.discNext)
    check_value("Replacement starts at old tail", 2, m.idxOf["2"])
    first = "#EXT-X-DISCONTINUITY" + nl + duration + "s090.ts" + nl
    check_value("Replacement segment boundary", first, m.segBlk["2"])
end sub

sub check_discontinuities()
    reset_window()
    nl = Chr(10)
    crlf = Chr(13) + nl
    header = "#EXTM3U" + crlf + "#EXT-X-MEDIA-SEQUENCE:40" + crlf
    header = header + "#EXT-X-DISCONTINUITY-SEQUENCE:7" + crlf
    first = header + "same.ts" + crlf + "#EXT-X-DISCONTINUITY" + crlf
    first = first + "#EXT-X-GAP" + crlf + "same.ts" + crlf
    IngestManifest(first, m.origin)
    check_value("Repeated URI at new sequence", 2, m.nextIdx)
    check_value("Declared epoch before transition", 7, m.discBefore["1"])
    marker = "#EXT-X-DISCONTINUITY" + nl
    block = marker + "#EXT-X-GAP" + nl + "same.ts" + nl
    check_value("CRLF gap stays with segment", block, m.segBlk["1"])
    IngestManifest(first, m.origin)
    check_value("Replay counts marker once", 8, m.discNext)
    tail = "#EXT-X-MEDIA-SEQUENCE:41" + nl
    tail = tail + "#EXT-X-DISCONTINUITY-SEQUENCE:8" + nl
    IngestManifest(tail + "same.ts" + nl + "next.ts" + nl, m.origin)
    check_value("Overlap appends only new tail", 3, m.nextIdx)
    check_value("Overlap does not add marker", "next.ts" + nl, m.segBlk["2"])
    removed = "#EXT-X-MEDIA-SEQUENCE:43" + nl
    removed = removed + "#EXT-X-DISCONTINUITY-SEQUENCE:9" + nl
    IngestManifest(removed + "after.ts" + nl, m.origin)
    check_value("Removed boundary detected", 9, m.discNext)
    jump = "#EXT-X-MEDIA-SEQUENCE:46" + nl + marker + "jump.ts" + nl
    IngestManifest(jump, m.origin)
    check_value("Gap plus marker increments once", 10, m.discNext)
    check_value("Single line for gap", marker + "jump.ts" + nl, m.segBlk["4"])
    more = "#EXT-X-MEDIA-SEQUENCE:47" + nl
    for segment = 1 to 21
        more = more + "s" + segment.ToStr() + ".ts" + nl
    end for
    IngestManifest(more, m.origin)
    expected = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:20" + nl
    expected = expected + "#EXT-X-DISCONTINUITY-SEQUENCE:10" + nl
    expected = expected + "s16.ts" + nl + "s17.ts" + nl + "s18.ts" + nl
    expected = expected + "s19.ts" + nl + "s20.ts" + nl + "s21.ts" + nl
    check_value("Rendered sliding window", expected, AccumulateAndBuild())
    check_value("Retained segment count", 24, m.segKeys.Count())
    check_value("First evicted block", true, m.segBlk["0"] = invalid)
    check_value("Second evicted epoch", true, m.discBefore["1"] = invalid)
    check_value("First retained index", 2, m.idxOf[m.segKeys[0]])
    check_value("Served segment count", 6, m.servedN)
end sub

sub Main()
    m.failures = 0
    m.origin = "http://origin.invalid/live.m3u8"
    check_origin_restart()
    check_discontinuities()
    check_origin_failover()
    print "FAILURES="; m.failures.ToStr()
end sub

' Se sustituye la transferencia de red. FetchManifest sigue en uso.
sub record_manifest_url(url as String)
    _brs_.testData.request_url = url
end sub

sub skip_certificate(path as String)
end sub

sub skip_initialization()
end sub

sub record_manifest_header(name as String, value as String)
    if name = "Origin" then _brs_.testData.origin_header = value
end sub

sub skip_transfer_rate(rate as Integer, seconds as Integer)
end sub

function read_manifest_response() as String
    request = _brs_.testData
    request.urls.Push(request.request_url)
    request.headers.Push(request.origin_header)
    if request.request_url = request.primary then return request.first
    return request.backup
end function

sub check_origin_failover()
    reset_window()
    alt = "http://alternate.invalid/live.m3u8"
    m.candUrls = [m.origin, alt]
    m.candHeaders = [{Origin: "primary"}, {Origin: "alternate"}]
    m.candIdx = 0
    nl = Chr(10)
    head = "#EXTM3U" + nl + "#EXT-X-MEDIA-SEQUENCE:"
    fixture = _brs_.testData
    fixture.urls = []
    fixture.headers = []
    fixture.primary = m.origin
    fixture.first = head + "31" + nl + "main.ts" + nl
    fixture.backup = head + "7" + nl + "other.ts" + nl
    _brs_.mockComponent("roUrlTransfer", {
        SetUrl: record_manifest_url
        SetCertificatesFile: skip_certificate
        InitClientCertificates: skip_initialization
        AddHeader: record_manifest_header
        SetMinimumTransferRate: skip_transfer_rate
        GetToString: read_manifest_response
    })
    first = AccumulateAndBuild()
    check_value("Primary playlist", head + "0" + nl + "main.ts" + nl, first)
    check_value("Primary usable window returns immediately", 1, fixture.urls.Count())
    check_value("Primary repeated segment once", 1, m.nextIdx)
    check_value("Primary header sent", "primary", fixture.headers[0])
    fixture.first = "unavailable"
    switched = AccumulateAndBuild()
    check_value("Fallback attempts", 5, fixture.urls.Count())
    check_value("Retry before switching", m.origin, fixture.urls[3])
    check_value("Next origin requested", alt, fixture.urls[4])
    check_value("Alternate header sent", "alternate", fixture.headers[4])
    check_value("Alternate becomes current", 1, m.candIdx)
    check_value("Alternate URL retained", alt, m.srcUrl)
    check_value("Alternate fields retained", "alternate", m.headers.Origin)
    check_value("Lower sequence retained", 7, m.lastSourceSeq)
    check_value("One segment per origin", 2, m.servedN)
    boundary = "#EXT-X-DISCONTINUITY" + nl + "other.ts" + nl
    check_value("One switching marker", boundary, m.segBlk["1"])
    check_value("One alternate epoch", 1, m.discNext)
    repeated = AccumulateAndBuild()
    check_value("Alternate stays preferred", alt, fixture.urls[5])
    check_value("Repeated fallback stable", switched, repeated)
    fixture.backup = ""
    stale = AccumulateAndBuild()
    check_value("Both unavailable preserve window", switched, stale)
    check_value("Both unavailable retain owner", alt, m.srcUrl)
    check_value("Both unavailable retry count", 14, fixture.urls.Count())
    fixture.first = head + "32" + nl + "return.ts" + nl
    restored = AccumulateAndBuild()
    tail = "#EXT-X-DISCONTINUITY" + nl + "return.ts" + nl
    check_value("Restored playlist tail", switched + tail, restored)
    check_value("Primary restored", 0, m.candIdx)
    check_value("Primary fields restored", "primary", m.headers.Origin)
    check_value("Restored epoch", 2, m.discNext)
    check_value("Restored segment count", 3, m.servedN)
    _brs_.resetMocks()
end sub
