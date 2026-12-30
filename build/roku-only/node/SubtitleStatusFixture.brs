function NewFixtureObject(name as String) as Object
    if name = "roUrlTransfer"
        if m.noTransfer = true then return invalid
        return { SetCertificatesFile: IgnoreString, InitClientCertificates: IgnoreCall, SetUrl: IgnoreString, GetToFile: FetchFile, GetToString: FetchText, fetches:m.fetches, status:m.status, emptyResponse:m.emptyResponse }
    end if
    if m.noBytes = true then return invalid
    return { ReadFile: ReadSubtitleFile, readOk:m.readOk }
end function
sub IgnoreString(arg as String)
end sub
sub IgnoreCall()
end sub
function FetchFile(path as String) as Integer
    m.fetches.Push("file")
    return m.status
end function
function FetchText() as String
    m.fetches.Push("text")
    if m.emptyResponse = true then return ""
    return "1" + Chr(10) + "00:00:01,000 --> 00:00:02,000" + Chr(10) + "Texto de prueba"
end function
function ReadSubtitleFile(path as String) as Boolean
    return m.readOk
end function
sub RemoveFixtureFile(path as String)
    m.removals = m.removals + 1
end sub
function BytesToUtf8(bytes as Object) as Dynamic
    if m.invalidEncoding = true then return invalid
    if m.emptyResponse = true then return ""
    return "1" + Chr(10) + "00:00:01,000 --> 00:00:02,000" + Chr(10) + "Texto desde archivo"
end function
sub Main()
    m.failures = 0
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
    print "FAILURES="; m.failures
end sub
