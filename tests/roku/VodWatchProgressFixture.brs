function FakeWatchRegistry() as Object
    return m.registry
end function
function ProgressExists(key as String) as Boolean
    return m.raw <> ""
end function
function ProgressRead(key as String) as String
    return m.raw
end function
function ProgressWrite(key as String, raw as String) as Boolean
    m.raw = raw
    m.writes++
    return true
end function
function ProgressFlush() as Boolean
    return true
end function
sub Main()
    m.failures = 0
    m.registry = {raw:"", writes:0, Exists:ProgressExists, Read:ProgressRead, Write:ProgressWrite, Flush:ProgressFlush}
    p = {contentId:"chapter-one",seriesId:"series-one",generation:1,attempt:1,position:0}
    ObserveVodWatchProgress(p,100)
    p.position = 40
    ObserveVodWatchProgress(p,101)
    check_value("Zero and first sample do not persist", 0, m.registry.writes)
    p.position = 41
    ObserveVodWatchProgress(p,102)
    check_value("Owned advance persists one sample", 1, m.registry.writes)
    p.position = 42
    ObserveVodWatchProgress(p,103)
    check_value("Write cadence remains bounded", 1, m.registry.writes)
    p.position = 0
    ObserveVodWatchProgress(p,120)
    check_value("Zero preserves stored positive position", 41, ParseJson(m.registry.raw)[0].position)
    p.attempt = 2
    p.position = 80
    ObserveVodWatchProgress(p,121)
    check_value("New attempt cannot persist first sample", 1, m.registry.writes)
    p.position = 81
    ObserveVodWatchProgress(p,122)
    check_value("Confirmed successor persists current position", 81, ParseJson(m.registry.raw)[0].position)
    p.contentId = "https://fixture.invalid/private"
    p.position = 90
    ObserveVodWatchProgress(p,140)
    p.position = 91
    ObserveVodWatchProgress(p,141)
    check_value("Route-like identities are not persisted", 2, m.registry.writes)
    check_value("No route metadata enters registry", true, Instr(1,m.registry.raw,"https") = 0)
    ' Un proceso/reproductor nuevo conserva sólo la evidencia del registro.
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressLastWrite = invalid
    check_value("Fresh session reads exact title and series", 81, ReadVodWatchPosition("chapter-one", "series-one"))
    check_value("Same episode ID in another series does not match", invalid, ReadVodWatchPosition("chapter-one", "series-other"))
    check_value("Invalid identity cannot retrieve progress", invalid, ReadVodWatchPosition("https://fixture.invalid", ""))
    m.registry.raw = "[{""contentId"":""chapter-one"",""seriesId"":""series-one"",""position"":86401}]"
    check_value("Out-of-horizon record is not offered", invalid, ReadVodWatchPosition("chapter-one", "series-one"))
    print "FAILURES=";m.failures
end sub
