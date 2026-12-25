sub Main()
    m.failures = 0
    check_value("brs has no roStreamSocket", true, CreateObject("roStreamSocket") = invalid)
    check_value("brs has no roUrlTransfer", true, CreateObject("roUrlTransfer") = invalid)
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
    origin = ReadAsciiFile("pkg:/origin.txt")
    IngestManifest(ReadAsciiFile("pkg:/response-one.m3u8"), origin)
    check_value("First real response adds its two segments", 2, m.nextIdx)
    IngestManifest(ReadAsciiFile("pkg:/response-two.m3u8"), origin)
    check_value("Overlap response appends only new segments", 4, m.nextIdx)
    IngestManifest(ReadAsciiFile("pkg:/response-one.m3u8"), origin)
    check_value("Old response does not rewind sequence", 3, m.lastSourceSeq)
    result = AccumulateAndBuild()
    check_value("Output window contains four segments", 4, m.servedN)
    check_value("Local window begins at sequence zero", 0, m.servedSeq)
    print "BEGIN_MANIFEST"
    print result
    print "END_MANIFEST"
    print "FAILURES="; m.failures
end sub
