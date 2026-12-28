sub pass_url(value as String)
    m.target = value
end sub
sub noop_string(value as String)
end sub
sub noop_object(value as Dynamic)
end sub
sub noop_header(name as String, value as String)
end sub
sub noop_noargs()
end sub
function start_post(value as String) as Boolean
    m.started = true
    return true
end function
sub stop_transfer()
    m.cancelled = true
    m.cancelCount = m.cancelCount + 1
end sub
function SyntheticTransfer() as Object
    req = {SetUrl:pass_url, AddHeader:noop_header, EnableEncodings:noop_object,
           SetCertificatesFile:noop_string, InitClientCertificates:noop_noargs,
           SetMessagePort:noop_object, AsyncPostFromString:start_post, AsyncCancel:stop_transfer,
           started:false, cancelled:false, cancelCount:0, identity:m.sent.Count()+1, GetIdentity:IdentityOf}
    m.sent.Push(req)
    return req
end function
function IdentityOf() as Integer
    return m.identity
end function
function KindOf() as Integer
    return m.eventKind
end function
function status_of() as Integer
    return m.statusCode
end function
function string_of() as String
    return m.response
end function
function WaitControlled(milliseconds as Integer, p as Dynamic) as Dynamic
    m.waits.Push(milliseconds)
    ix = m.waits.Count() - 1
    n = m.schedule[ix]
    if n = 0 then return invalid
    identity = m.sent.Peek().identity
    if m.foreignEvent then identity += 100
    return {GetSourceIdentity:IdentityOf, GetInt:KindOf, identity:identity, eventKind:m.eventKind, syntheticUrlEvent:true, statusCode:n, response:"{}",GetResponseCode:status_of,GetString:string_of}
end function
sub XuperSaveHost(url as String)
    m.localSelection = m.localSelection + 1
end sub
sub reset_net(urls as Object, results as Object)
    m.top = {urls:urls, body:"fixture", error:"", rawResp:""}
    m.schedule = results
    m.sent = []
    m.waits = []
    m.localSelection = 0
    m.foreignEvent = false
    m.eventKind = 1
end sub
sub Main()
    m.failures = 0
    reset_net(["https://first.invalid/path"],[0])
    XuperTask()
    check_value("single transport waits twenty seconds by contract", "[20000]", FormatJson(m.waits))
    check_value("expired transfer cancelled", true, m.sent[0].cancelled)
    check_value("timeout marker originates in transfer task", "timeout_20s", m.top.error)
    reset_net(["https://first.invalid/path","https://next.invalid/path"],[0,200])
    XuperTask()
    check_value("multi endpoint uses eleven second per attempt budgets", "[11000,11000]", FormatJson(m.waits))
    check_value("only expired attempt cancelled", true, m.sent[0].cancelled and not m.sent[1].cancelled)
    check_value("successful alternate response delivered", "{}", m.top.rawResp)
    check_value("success does not expose stale timeout", "", m.top.error)
    reset_net(["https://first.invalid/path"],[403])
    XuperTask()
    check_value("provider HTTP status distinct from timeout", "http_403", m.top.error)
    check_value("HTTP response is not transport expiry", false, m.sent[0].cancelled)
    print "FAILURES=";m.failures
end sub
