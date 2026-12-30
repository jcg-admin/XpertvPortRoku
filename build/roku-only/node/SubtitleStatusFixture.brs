function NewFixtureObject(name as String) as Object
    if name = "roUrlTransfer"
        if m.noTransfer = true then return invalid
        return { SetCertificatesFile: IgnoreString, InitClientCertificates: IgnoreCall, SetUrl: IgnoreString, GetToFile: FetchFile, GetToString: FetchText, SetMessagePort: IgnorePort, AsyncGetToFile: BeginAsyncFile, AsyncCancel: CancelAsyncFile, GetIdentity: TransferIdentity, fetches:m.fetches, status:m.status, emptyResponse:m.emptyResponse, refuseStart:m.refuseStart, cancellations:m.cancellations }
    end if
    if name = "roMessagePort"
        if m.noPort = true then return invalid
        return {}
    end if
    if name = "roFileSystem" then return { Stat: ReadFixtureStat, info:m.payloadInfo, afterInfo:m.payloadAfter, stats:m.statRequests }
    if m.noBytes = true then return invalid
    return { ReadFile: ReadSubtitleFile, Count: CountSubtitleFile, readOk:m.readOk, reads:m.readRequests, byteCount:m.byteCount }
end function
sub IgnoreString(arg as String)
end sub
sub IgnoreCall()
end sub
sub IgnorePort(port as Object)
end sub
function TransferIdentity() as Integer
    return 27
end function
function BeginAsyncFile(path as String) as Boolean
    m.fetches.Push("file")
    return not m.refuseStart
end function
function CancelAsyncFile() as Boolean
    m.cancellations.Push("cancel")
    return true
end function
function FixtureEventCode() as Integer
    return m.code
end function
function FixtureEventId() as Integer
    return m.owner
end function
function FixtureEventKind() as Integer
    return m.eventKind
end function
function FixtureEventType(event as Dynamic) as String
    if event = invalid then return "Invalid"
    return event.kind
end function
function WaitSubtitleFixture(timeout as Integer, port as Object) as Dynamic
    m.waits.Push(timeout)
    if m.noEvent then return invalid
    return {kind:m.eventType,owner:m.eventOwner,eventKind:m.eventKind,code:m.status,GetSourceIdentity:FixtureEventId,GetInt:FixtureEventKind,GetResponseCode:FixtureEventCode}
end function
function FetchFile(path as String) as Integer
    m.fetches.Push("file")
    return m.status
end function
function FetchText() as String
    m.fetches.Push("text")
    if m.emptyResponse = true then return ""
    return "1" + Chr(10) + "00:00:01,000 --> 00:00:02,000" + Chr(10) + "Texto de prueba"
end function
function ReadSubtitleFile(path as String, start = invalid as Dynamic, length = invalid as Dynamic) as Boolean
    m.reads.Push({start:start, length:length})
    return m.readOk
end function
function CountSubtitleFile() as Integer
    return m.byteCount
end function
function ReadFixtureStat(path as String) as Dynamic
    m.stats.Push(path)
    if m.stats.Count() > 1 and m.afterInfo <> invalid then return m.afterInfo
    return m.info
end function
sub RemoveFixtureFile(path as String)
    m.removals = m.removals + 1
end sub
function BytesToUtf8(bytes as Object) as Dynamic
    if m.invalidEncoding = true then return invalid
    if m.emptyResponse = true then return ""
    if m.customText <> invalid then return m.customText
    return "1" + Chr(10) + "00:00:01,000 --> 00:00:02,000" + Chr(10) + "Texto desde archivo"
end function
sub Main()
    m.failures = 0
    PrepareBodyFixture(100)
    for each status in [404, 410, 503, 0, 200]
        m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[]}
        m.fetches = []
        m.removals = 0
        m.status = status
        m.readOk = false
        RunSrt()
        if status <> 200
            check_value(status.ToStr() + ": no second transfer after failure", "file", m.fetches.Join("|"))
            check_value(status.ToStr() + ": no cues from failed transfer", 0, m.top.cues.Count())
        else
            if m.checkReadFailurePolicy
                check_value("A failed local read cannot cause a second unauthorized response", "file", m.fetches.Join("|"))
                check_value("A failed local read cannot deliver subtitle cues", 0, m.top.cues.Count())
            else
                check_value("Successful download retains fallback for local read failure", "file|text", m.fetches.Join("|"))
                check_value("Successful fallback still parses SRT", "Texto de prueba", m.top.cues[0].t)
            end if
        end if
        check_value(status.ToStr() + ": temp is removed", 1, m.removals)
    end for
    m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[]}
    m.fetches = []
    m.readOk = true
    RunSrt()
    check_value("Successful byte path avoids a second transfer", "file", m.fetches.Join("|"))
    check_value("Successful byte path parses SRT", "Texto desde archivo", m.top.cues[0].t)
    if m.checkReadFailurePolicy
        m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[],resultCode:""}
        m.readOk = false
        m.fetches = []
        m.status = 200
        RunSrt()
        check_value("Local read failure has its own sanitized result", "local_read_error", m.top.resultCode)
    end if
    if m.checkReceipt
        for each status in [401, 403, 503, 0, 200]
            m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[],resultCode:""}
            m.status = status
            m.readOk = m.checkReadFailurePolicy and status = 200
            m.emptyResponse = (status = 200)
            RunSrt()
            expected = "http_error"
            if status = 401 or status = 403 then expected = "access_denied"
            if status = 0 then expected = "transport_error"
            if status = 200 then expected = "no_cues"
            check_value("Task publishes sanitized result " + status.ToStr(), expected, m.top.resultCode)
        end for
        m.top = {url:"",cues:[],resultCode:""}
        RunSrt()
        check_value("Missing URL discloses no address", "missing_source", m.top.resultCode)
        m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[],resultCode:""}
        m.readOk = true
        m.emptyResponse = false
        RunSrt()
        check_value("Downloaded and parsed cues are ready", "ready", m.top.resultCode)
    end if
    if m.checkAllocation
        m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[],resultCode:""}
        m.noTransfer = true
        m.fetches = []
        m.removals = 0
        RunSrt()
        check_value("Missing transfer object fails without a request", true, m.top.resultCode = "transport_error" and m.fetches.Count() = 0 and m.top.cues.Count() = 0)
        m.noTransfer = false
        m.noBytes = true
        m.status = 200
        RunSrt()
        check_value("Missing byte array rejects downloaded payload and removes temp", true, m.top.resultCode = "local_read_error" and m.fetches.Join("|") = "file" and m.removals = 1 and m.top.cues.Count() = 0)
    end if
    if m.checkInvalidEncoding
        m.top = {url:"https://subtitles.invalid/fixture.srt", cues:[], resultCode:""}
        m.status = 200
        m.readOk = true
        m.invalidEncoding = true
        m.fetches = []
        RunSrt()
        check_value("Invalid declared encoding reports distinct failure and no cues", true, m.top.resultCode = "invalid_encoding" and m.top.cues.Count() = 0 and m.fetches.Join("|") = "file")
    end if
    if m.checkPayloadBudget then CheckBodyBudget()
    if m.checkDeadline then CheckTransferDeadline()
    print "FAILURES="; m.failures
end sub

sub PrepareBodyFixture(size as Integer)
    m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[],resultCode:""}
    m.status = 200
    m.readOk = true
    m.noTransfer = false
    m.noBytes = false
    m.noPort = false
    m.refuseStart = false
    m.noEvent = false
    m.eventType = "roUrlEvent"
    m.eventOwner = 27
    m.eventKind = 1
    m.waits = []
    m.cancellations = []
    m.payloadInfo = {type:"file", size:size}
    m.payloadAfter = invalid
    m.byteCount = size
    m.customText = invalid
    m.emptyResponse = false
    m.invalidEncoding = false
    m.fetches = []
    m.removals = 0
    m.statRequests = []
    m.readRequests = []
end sub

function BodyRejected(code as String) as Boolean
    return m.top.resultCode = code and m.top.cues.Count() = 0 and m.removals = 1 and m.fetches.Join("|") = "file"
end function

sub CheckBodyBudget()
    PrepareBodyFixture(1048577)
    RunSrt()
    check_value("Oversized file rejected before byte read", true, BodyRejected("payload_too_large") and m.readRequests.Count() = 0)
    PrepareBodyFixture(100)
    m.payloadInfo = invalid
    RunSrt()
    check_value("Missing file size is rejected", true, BodyRejected("local_read_error") and m.readRequests.Count() = 0)
    PrepareBodyFixture(100)
    m.payloadInfo.size = "100"
    RunSrt()
    check_value("String file size is rejected", true, BodyRejected("local_read_error") and m.readRequests.Count() = 0)
    PrepareBodyFixture(1048576)
    RunSrt()
    bounded = false
    if m.readRequests.Count() = 1
        request = m.readRequests[0]
        bounded = request.start = 0 and request.length = 1048576
    end if
    check_value("Exact file cap uses bounded read", true, m.top.resultCode = "ready" and bounded and m.statRequests.Count() = 2 and m.removals = 1)
    PrepareBodyFixture(0)
    RunSrt()
    check_value("Empty file is not read", true, BodyRejected("no_cues") and m.readRequests.Count() = 0)
    PrepareBodyFixture(100)
    m.byteCount = 99
    RunSrt()
    check_value("Short byte read is rejected", true, BodyRejected("local_read_error"))
    PrepareBodyFixture(100)
    m.payloadAfter = {type:"file",size:101}
    RunSrt()
    check_value("Changed file size is rejected", true, BodyRejected("local_read_error"))
    PrepareBodyFixture(1048577)
    m.status = 403
    RunSrt()
    check_value("HTTP denial precedes file budget", true, BodyRejected("access_denied") and m.statRequests.Count() = 0 and m.readRequests.Count() = 0)
    PrepareBodyFixture(100)
    prefix = "1" + Chr(10) + "00:00:01,000 --> 00:00:02,000" + Chr(10)
    m.customText = prefix + String(16385, "x") + Chr(10) + Chr(10) + prefix + "Valid"
    RunSrt()
    check_value("Oversized cue rejects complete response", true, BodyRejected("payload_too_large"))
    PrepareBodyFixture(100)
    block = prefix + "Valid" + Chr(10) + Chr(10)
    many = block
    for i = 1 to 13
        many = many + many
    end for
    m.customText = many + block
    RunSrt()
    check_value("Excessive cues reject complete response", true, BodyRejected("payload_too_large"))
    PrepareBodyFixture(100)
    m.customText = String(3145729, "x")
    RunSrt()
    check_value("Expanded decoded text is bounded", true, BodyRejected("payload_too_large"))
end sub

sub CheckTransferDeadline()
    PrepareBodyFixture(100)
    m.noEvent = true
    RunSrt()
    check_value("Transfer deadline cancels once and publishes timeout",true,BodyRejected("transport_timeout") and m.cancellations.Count()=1 and m.waits.Count()=1 and m.waits[0]=15000 and m.statRequests.Count()=0)
    PrepareBodyFixture(100)
    m.eventOwner = 99
    RunSrt()
    check_value("Foreign completion cannot deliver subtitles",true,BodyRejected("transport_error") and m.cancellations.Count()=1 and m.statRequests.Count()=0)
    PrepareBodyFixture(100)
    m.eventKind = 2
    RunSrt()
    check_value("Nonfinal response cannot deliver subtitles",true,BodyRejected("transport_error") and m.cancellations.Count()=1 and m.statRequests.Count()=0)
    PrepareBodyFixture(100)
    m.eventType = "roSGNodeEvent"
    RunSrt()
    check_value("Unexpected event cannot deliver subtitles",true,BodyRejected("transport_error") and m.cancellations.Count()=1 and m.statRequests.Count()=0)
    PrepareBodyFixture(100)
    m.refuseStart = true
    RunSrt()
    check_value("Failed start never waits or reads bytes",true,BodyRejected("transport_error") and m.waits.Count()=0 and m.cancellations.Count()=0 and m.statRequests.Count()=0)
    PrepareBodyFixture(100)
    m.noPort = true
    RunSrt()
    check_value("Missing message port cannot start transfer",true,m.top.resultCode="transport_error" and m.fetches.Count()=0 and m.waits.Count()=0 and m.removals=0)
    PrepareBodyFixture(100)
    RunSrt()
    check_value("Owned completion preserves cues and bounded wait",true,m.top.resultCode="ready" and m.top.cues.Count()=1 and m.waits.Count()=1 and m.waits[0]=15000 and m.cancellations.Count()=0 and m.removals=1)
    PrepareBodyFixture(100)
    m.status=403
    RunSrt()
    check_value("Owned HTTP rejection preserves classification and no retry",true,BodyRejected("access_denied") and m.cancellations.Count()=0 and m.statRequests.Count()=0)
end sub
