function NewFixtureObject(name as String) as Object
    if name = "roUrlTransfer"
        return { SetCertificatesFile: IgnoreString, InitClientCertificates: IgnoreCall, SetUrl: IgnoreString, GetToFile: FetchFile, GetToString: FetchText, fetches:m.fetches, status:m.status }
    end if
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
    return "1" + Chr(10) + "00:00:01,000 --> 00:00:02,000" + Chr(10) + "Texto de prueba"
end function
function ReadSubtitleFile(path as String) as Boolean
    return m.readOk
end function
sub RemoveFixtureFile(path as String)
    m.removals = m.removals + 1
end sub
function BytesToUtf8(bytes as Object) as String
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
            check_value("Successful download retains fallback for local read failure", "file|text", m.fetches.Join("|"))
            check_value("Successful fallback still parses SRT", "Texto de prueba", m.top.cues[0].t)
        end if
        check_value(status.ToStr() + ": temp is removed", 1, m.removals)
    end for
    m.top = {url:"https://subtitles.invalid/fixture.srt",cues:[]}
    m.fetches = []
    m.readOk = true
    RunSrt()
    check_value("Successful byte path avoids a second transfer", "file", m.fetches.Join("|"))
    check_value("Successful byte path parses SRT", "Texto desde archivo", m.top.cues[0].t)
    print "FAILURES="; m.failures
end sub
