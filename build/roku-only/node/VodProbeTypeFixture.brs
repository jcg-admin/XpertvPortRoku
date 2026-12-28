function Elapsed() as Integer
    if m.owner.elapsed = invalid then return 0
    return m.owner.elapsed
end function
sub Noop(value = invalid as Dynamic, other = invalid as Dynamic)
end sub
function StartRequest() as Boolean
    return true
end function
function FakeTransfer() as Object
    return {SetUrl:Noop, AddHeader:Noop, SetCertificatesFile:Noop, InitClientCertificates:Noop, SetMessagePort:Noop, AsyncGetToString:StartRequest, AsyncCancel:Noop}
end function
function Code() as Integer
    return m.status
end function
function Headers() as Object
    if Type(m.headers) <> "roArray" then return m.headers
    collapsed = {}
    for each entry in m.headers
        for each name in entry
            collapsed[LCase(name)] = entry[name]
        end for
    end for
    return collapsed
end function
function HeadersArray() as Object
    if Type(m.headers) = "roArray" then return m.headers
    rows = []
    for each name in m.headers
        entry = {}
        entry[name] = m.headers[name]
        rows.Push(entry)
    end for
    return rows
end function
function FixtureWait() as Dynamic
    response = m.responses[m.tried]
    m.tried = m.tried + 1
    if m.completionTick <> invalid then m.elapsed = m.completionTick
    if response = invalid then return invalid
    return {synthetic:true, status:response[0], headers:response[1], GetResponseCode:Code, GetResponseHeaders:Headers, GetResponseHeadersArray:HeadersArray}
end function
sub CheckProbe(label as String, responses as Object, index as Integer, expectedOutcome as String, tries as Integer)
    m.responses = responses
    m.tried = 0
    m.top = {urls:["fixture-one","fixture-two"], sourceOutcome:""}
    Probe()
    check_value(label, true, m.top.selectedIndex = index and m.top.sourceOutcome = expectedOutcome and m.tried = tries and (m.top.okUrl = "") = (index = -1))
end sub
sub Main()
    m.failures = 0
    CheckProbe("Explicit HTML is skipped for typed video", [[200,{"Content-Type":"Text/HTML; charset=utf-8"}],[206,{"content-type":"video/mp4"}]], 1, "", 2)
    CheckProbe("HTML followed by JSON does not fall back", [[200,{"Content-Type":"text/html"}],[200,{"Content-Type":"application/problem+json"}]], -1, "non_media", 2)
    CheckProbe("Explicit nonmedia does not mask an inconclusive fallback", [[200,{"Content-Type":"application/json"}],invalid], 1, "", 2)
    CheckProbe("Denied access never probes the next route", [[403,{}],[206,{"content-type":"video/mp4"}]], -1, "access_denied", 1)
    CheckProbe("Missing content type keeps an otherwise successful response", [[200,{}]], 0, "", 1)
    CheckProbe("Generic content type retains compatibility", [[200,{"Content-Type":"application/octet-stream"}]], 0, "", 1)
    if CheckObservedFormats() then CheckObservedTypes()
    if CheckCdnSignal()
        print "CDN_FIXTURE_BEGIN"
        CheckProbe("Typed response stays usable", [[206,{"content-type":"video/mp4; detail=fixture-secret","x-fixture":"fixture-private.invalid"}]], 0, "", 1)
        CheckProbe("Denied access remains terminal", [[401,{"content-type":"application/json"}]], -1, "access_denied", 1)
        CheckProbe("Out-of-range code does not change fallback", [[600,{}],invalid], 0, "", 2)
        CheckProbe("Nonmedia classifications stay terminal", [[200,{"content-type":"text/html"}],[200,{"content-type":"application/json"}]], -1, "non_media", 2)
    end if
    if CheckMimeContrast() then CheckConflictingHints()
    if CheckDuplicateMime() then CheckDuplicateMimeDisposition()
    if CheckNoContent() then CheckNoContentDisposition()
    if CheckZeroLength() then CheckZeroLengthDisposition()
    if CheckLateCompletion() then CheckLateProbeCompletion()
    print "FAILURES=";m.failures
end sub

sub CheckObservedTypes()
    for each entry in [[" ViDeO/Mp4 ; charset=binary","mp4"],["application/vnd.apple.mpegurl","hls"],["application/dash+xml","dash"],["video/mp2t","ts"],["video/x-matroska","mkv"]]
        m.responses = [[206,{"CoNtEnT-TyPe":entry[0]}]]
        m.tried = 0
        Probe()
        check_value("Recognized MIME is normalized as " + entry[1], entry[1], m.top.observedFormat)
    end for
    m.responses = [[200,{"content-type":"application/octet-stream"}]]
    m.tried = 0
    Probe()
    check_value("Generic MIME clears the previous observation", "", m.top.observedFormat)
    m.responses = [[200,{"content-type":"video/mp4, video/mp2t"}]]
    m.tried = 0
    Probe()
    check_value("Multiple MIME values do not select a format", "", m.top.observedFormat)
    m.responses = [[503,{"content-type":"video/mp4"}],invalid]
    m.tried = 0
    Probe()
    check_value("Failed probes and timeout fallbacks never report a format", "", m.top.observedFormat)
end sub

sub CheckConflictingHints()
    print "MIME_CONTRAST_BEGIN"
    route = "https://contrast-fixture.invalid/start.mp4?label=.ts"
    RunContrastRoute(route, 206, "application/vnd.apple.mpegurl")
    check_value("Selected MIME differs from the MP4 URL hint without rejecting the route", true, StreamFormatForUrl(route) = "mp4" and m.top.observedFormat = "hls" and m.top.selectedIndex = 0 and m.tried = 1)
    RunContrastRoute(route, 200, "application/octet-stream")
    check_value("Generic MIME neither replaces the URL hint nor rejects the route", true, StreamFormatForUrl(route) = "mp4" and m.top.observedFormat = "" and m.top.selectedIndex = 0 and m.tried = 1)
    for each code in [401,403]
        RunContrastRoute(route, code, "application/vnd.apple.mpegurl")
        check_value("Access rejection is terminal despite a known MIME: " + code.ToStr(), true, m.tried = 1 and m.top.sourceOutcome = "access_denied" and m.top.observedFormat = "" and m.top.okUrl = "")
    end for
end sub

sub RunContrastRoute(route as String, code as Integer, mime as String)
    m.responses = [[code, {"content-type":mime}],[206,{"content-type":"video/mp4"}]]
    m.tried = 0
    m.top = {urls:[route,"https://contrast-fixture.invalid/alternate.mp4"]}
    Probe()
end sub

sub CheckDuplicateMimeDisposition()
    mp4 = {"Content-Type":"video/mp4"}
    html = {"content-type":"text/html"}
    json = {"content-type":"application/json"}
    for each pair in [[mp4, html],[html, mp4],[mp4, json],[html, json]]
        m.responses = [[206,pair],[206,mp4]]
        m.tried = 0
        m.top = {urls:["fixture-one","fixture-two"]}
        Probe()
        check_value("Contradictory MIME fields stay unknown and do not reject a route", true, m.top.selectedIndex = 0 and m.top.observedFormat = "" and m.tried = 1)
    end for
    m.responses = [[200,{"Content-Type":"text/html; charset=utf-8, video/mp4"}],[200,mp4]]
    m.tried = 0
    Probe()
    check_value("Merged contradictory MIME cannot support an explicit HTML finding", true, m.top.selectedIndex = 0 and m.top.observedFormat = "" and m.tried = 1)

    m.responses = [[206,[mp4,{"content-type":" Video/MP4; charset=binary"}]]]
    m.tried = 0
    Probe()
    check_value("Equivalent normalized MIME fields retain the format", "mp4", m.top.observedFormat)

    m.responses = [[200,[html,{"Content-Type":"text/html; charset=utf-8"}]],[206,mp4]]
    m.tried = 0
    Probe()
    check_value("Equivalent HTML fields remain an explicit rejection of that route", true, m.top.selectedIndex = 1 and m.tried = 2)

    for each denied in [401,403]
        m.responses = [[denied,[html,mp4]],[206,mp4]]
        m.tried = 0
        Probe()
        check_value("Ambiguous MIME never weakens access denial", true, m.top.selectedIndex = -1 and m.top.sourceOutcome = "access_denied" and m.tried = 1)
    end for
end sub

sub CheckNoContentDisposition()
    typed = {"Content-Type":"video/mp4"}
    for each code in [204,205]
        CheckProbe("Bodyless HTTP status cannot hide an available route: " + code.ToStr(), [[code,typed],[206,typed]], 1, "", 2)
    end for
    CheckProbe("Explicitly bodyless routes cannot become fallback", [[204,typed],[205,typed]], -1, "non_media", 2)
    CheckProbe("Bodyless response does not displace an inconclusive alternate", [[204,typed],invalid], 1, "", 2)
end sub

sub CheckZeroLengthDisposition()
    empty = [{"Content-Type":"video/mp4"},{"Content-Length":"0"}]
    normal = [{"Content-Type":"video/mp4"},{"Content-Length":"17"}]
    encoded = [{"Content-Type":"video/mp4"},{"Content-Length":"0"},{"Transfer-Encoding":"chunked"}]
    ambiguous = [{"Content-Type":"video/mp4"},{"Content-Length":"0"},{"content-length":"17"}]
    CheckProbe("Explicit zero length cannot mask a viable alternate", [[200,empty],[206,normal]], 1, "", 2)
    CheckProbe("Explicitly empty routes cannot become fallback", [[200,empty],[200,empty]], -1, "non_media", 2)
    CheckProbe("An inconclusive alternate remains available after empty response", [[200,empty],invalid], 1, "", 2)
    CheckProbe("Transfer encoding is not proof that content length applies", [[200,encoded]], 0, "", 1)
    CheckProbe("Conflicting lengths do not establish a bodyless response", [[200,ambiguous]], 0, "", 1)
    CheckProbe("Positive explicit length remains eligible", [[200,normal]], 0, "", 1)
end sub

sub CheckLateProbeCompletion()
    typed = {"Content-Type":"video/mp4"}
    m.elapsed = 0
    m.completionTick = 999
    m.responses = [[206,typed]]
    m.tried = 0
    m.top = {urls:["fixture-one"], budgetMs:1000}
    Probe()
    check_value("Completion before deadline confirms the observed MIME", true, m.top.observedFormat = "mp4" and m.top.selectedIndex = 0 and m.tried = 1)

    m.elapsed = 0
    m.completionTick = 1000
    m.tried = 0
    m.responses = [[206,typed],[206,typed]]
    m.top = {urls:["fixture-one","fixture-two"], budgetMs:1000}
    Probe()
    check_value("Completion at deadline remains only an inconclusive fallback", true, m.top.observedFormat = "" and m.top.selectedIndex = 0 and m.tried = 1)

    m.elapsed = 0
    m.completionTick = 1001
    m.tried = 0
    m.responses = [[403,typed],[206,typed]]
    Probe()
    check_value("Late access denial remains terminal", true, m.top.sourceOutcome = "access_denied" and m.top.selectedIndex = -1 and m.tried = 1)

    m.elapsed = 0
    m.completionTick = 1001
    m.tried = 0
    m.responses = [[200,{"Content-Type":"text/html"}]]
    m.top.urls = ["fixture-one"]
    Probe()
    check_value("Late explicit nonmedia cannot become the fallback", true, m.top.sourceOutcome = "non_media" and m.top.selectedIndex = -1 and m.tried = 1)
end sub
