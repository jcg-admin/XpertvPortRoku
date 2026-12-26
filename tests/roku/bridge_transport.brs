' Las sustituciones se limitan a transferencia, puerto y evento de brs.
sub bind_port(port as Object)
    _brs_.testData.port_bound = true
end sub

sub record_url(url as String)
    _brs_.testData.url = url
end sub

sub record_header(name as String, value as String)
    _brs_.testData.headers[name] = value
end sub

function record_post(body as String) as Boolean
    _brs_.testData.body = body
    return _brs_.testData.accept_post
end function

sub record_cancel()
    _brs_.testData.cancels = _brs_.testData.cancels + 1
end sub

function response_code() as Integer
    return m.code
end function

function response_text() as String
    return m.body
end function

function receive_reply(timeout as Integer, port as Object) as Dynamic
    _brs_.testData.deadline = timeout
    return _brs_.testData.reply
end function

' Type conserva su comportamiento para ParseJSON y cualquier otro valor.
function event_type(value as Dynamic) as String
    original = _brs_.testData.original_type
    if original(value) = "roAssociativeArray"
        if value.DoesExist("synthetic_kind") then return value.synthetic_kind
    end if
    return original(value)
end function

sub prepare_request(action as String, code as Integer, body as String)
    m.top = {
        generation: 17
        action: action
        bridgeHost: " service.invalid "
        payload: {sid: "active"}
    }
    _brs_.testData.port_bound = false
    _brs_.testData.headers = {}
    _brs_.testData.cancels = 0
    _brs_.testData.deadline = 0
    _brs_.testData.accept_post = true
    _brs_.testData.reply = {
        synthetic_kind: "roUrlEvent"
        code: code
        body: body
        GetResponseCode: response_code
        GetString: response_text
    }
end sub

sub check_start_reply()
    url = "http://media.invalid/current.m3u8"
    body = FormatJson({ok: true, sid: "returned", playUrl: url})
    prepare_request("SESSION", 200, body)
    m.top.payload = {startSec: 13}
    RunBridgeTask()
    check_value("Transfer bound to port", true, _brs_.testData.port_bound)
    expected = "http://service.invalid/session"
    check_value("Session endpoint", expected, _brs_.testData.url)
    sent = ParseJson(_brs_.testData.body)
    check_value("Seek in POST", 13, sent.startSec)
    check_value("Session deadline", 18000, _brs_.testData.deadline)
    check_value("Session success", true, m.top.result.ok)
    check_value("Reply generation", 17, m.top.result.generation)
    check_value("Reply SID", "returned", m.top.result.sid)
    check_value("Reply URL", url, m.top.result.playUrl)
    check_value("Success never cancels", 0, _brs_.testData.cancels)
    prepare_request("session", 200, FormatJson({ok: true, playUrl: url}))
    RunBridgeTask()
    check_value("URL alone accepted", true, m.top.result.ok)
    check_value("Missing SID becomes empty", "", m.top.result.sid)
    prepare_request("session", 200, FormatJson({ok: true, sid: "alone"}))
    RunBridgeTask()
    check_value("URL required", "transcode_failed", m.top.result.error)
end sub

sub check_stop_reply()
    prepare_request("stop", 200, FormatJson({ok: true}))
    m.top.bridgeHost = "https://other.invalid"
    RunBridgeTask()
    target_url = "https://other.invalid/stop"
    check_value("Stop endpoint", target_url, _brs_.testData.url)
    header = "X-XuperTV-Sid"
    check_value("Stop SID header", "active", _brs_.testData.headers[header])
    check_value("Stop POST body", "{}", _brs_.testData.body)
    check_value("Stop deadline", 1200, _brs_.testData.deadline)
    check_value("Stop confirms success", true, m.top.result.ok)
    prepare_request("stop", 200, FormatJson({ok: false}))
    m.top.payload = {sid: ""}
    RunBridgeTask()
    has_sid = _brs_.testData.headers.DoesExist(header)
    check_value("Empty SID omits header", false, has_sid)
    check_value("Stop refusal", "invalid_response", m.top.result.error)
end sub

sub check_transport_failures()
    prepare_request("session", 503, "")
    RunBridgeTask()
    check_value("HTTP rejection", "http_503", m.top.result.error)
    prepare_request("session", 200, "")
    _brs_.testData.reply.synthetic_kind = "roOtherEvent"
    RunBridgeTask()
    check_value("Unexpected event", "unexpected_event", m.top.result.error)
    prepare_request("session", 200, "")
    _brs_.testData.accept_post = false
    RunBridgeTask()
    check_value("Post refused", "async_request_failed", m.top.result.error)
    check_value("No wait after refusal", 0, _brs_.testData.deadline)
    check_value("No cancel after refusal", 0, _brs_.testData.cancels)
    for each action in ["session", "stop"]
        prepare_request(action, 200, "")
        _brs_.testData.reply = invalid
        RunBridgeTask()
        check_value(action + " timeout", "timeout", m.top.result.error)
        check_value(action + " timeout epoch", 17, m.top.result.generation)
        check_value(action + " cancel count", 1, _brs_.testData.cancels)
    end for
end sub

' Envía primero la respuesta más reciente. RunBridgeTask incluye
' la generación local de la petición en cada resultado.
sub emit_session_results()
    replies = []
    wire = invalid
    if _brs_.testData.wire_present then wire = ParseJson(_brs_.testData.wire_text)
    if _brs_.testData.wire_present
        if type(wire) <> "roAssociativeArray"
            print "NOT_RUN Invalid Desktop wire fixtures"
            return
        end if
    end if
    for each sid in ["current", "previous"]
        url = "http://service.invalid/" + sid + "/index.m3u8"
        body = FormatJson({ok: true, sid: sid, playUrl: url, encoder: "AVC"})
        code = 200
        if wire <> invalid
            frame = wire[sid]
            code = frame.code
            body = frame.body
        end if
        prepare_request("session", code, body)
        m.top.payload = {urls: ["http://media.invalid/" + sid + ".ts"]}
        RunBridgeTask()
        replies.Push(m.top.result)
    end for
    code = 503
    body = ""
    if wire <> invalid
        code = wire.rejected.code
        body = wire.rejected.body
    end if
    prepare_request("session", code, body)
    RunBridgeTask()
    check_value("Rejected session error", "http_503", m.top.result.error)
    check_value("Rejected session epoch", 17, m.top.result.generation)
    check_value("Rejected session status", false, m.top.result.ok)
    replies.Push(m.top.result)
    print "SESSION_RESULTS " + FormatJson(replies)
end sub

sub Main()
    m.failures = 0
    _brs_.testData.wire_present = false
    for each name in ListDir("pkg:/")
        if name = "bridge_wire_fixture.json"
            _brs_.testData.wire_present = true
            _brs_.testData.wire_text = ReadAsciiFile("pkg:/bridge_wire_fixture.json")
        end if
    end for
    prepare_request("session", 200, "")
    m.top.bridgeHost = "  "
    RunBridgeTask()
    check_value("No host before transport", "missing_host", m.top.result.error)
    check_value("Missing host generation", 17, m.top.result.generation)
    _brs_.testData.original_type = Type
    _brs_.mockComponent("roUrlTransfer", {
        SetMessagePort: bind_port
        SetUrl: record_url
        AddHeader: record_header
        AsyncPostFromString: record_post
        AsyncCancel: record_cancel
    })
    _brs_.mockComponent("roMessagePort", {})
    _brs_.mockFunction("wait", receive_reply)
    _brs_.mockFunction("type", event_type)
    check_start_reply()
    check_stop_reply()
    check_transport_failures()
    emit_session_results()
    _brs_.resetMocks()
    print "FAILURES="; m.failures.ToStr()
end sub
