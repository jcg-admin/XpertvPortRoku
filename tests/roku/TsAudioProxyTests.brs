' Caracteriza las funciones de la fuente real, sin iniciar la tarea de red.
sub Main()
    m.failures = 0
    m.requestPath = "/current/vod.ts"
    AssertEqual("request current GET", true, ValidProxyRequest("GET /current/vod.ts HTTP/1.1"))
    AssertEqual("request current HEAD", true, ValidProxyRequest("HEAD /current/vod.ts HTTP/1.0"))
    AssertEqual("request stale generation", false, ValidProxyRequest("GET /stale/vod.ts HTTP/1.1"))
    AssertEqual("request invalid method", false, ValidProxyRequest("POST /current/vod.ts HTTP/1.1"))
    AssertEqual("request incomplete", false, ValidProxyRequest("GET /current/vod.ts"))
    AssertEqual("request invalid protocol", false, ValidProxyRequest("GET /current/vod.ts HTTP/2"))
    AssertEqual("audio Latin Spanish", 0, ProxyAudioPenalty("es-MX"))
    AssertEqual("audio Spanish", 50, ProxyAudioPenalty("spa"))
    AssertEqual("audio Castilian", 200, ProxyAudioPenalty("es-ES"))
    AssertEqual("audio English", 800, ProxyAudioPenalty("eng"))
    AssertEqual("audio unknown", 1000, ProxyAudioPenalty("und"))
    AssertEqual("audio Portuguese", 3000, ProxyAudioPenalty("por"))
    tokens = ParseAudioInfoTokens(" spa / eng | ; por ")
    AssertEqual("audio token count", 3, tokens.Count())
    AssertEqual("audio token identity", "eng", tokens[1])
    parsed = ParseHttpUrl("http://example.invalid:8080/path")
    AssertEqual("HTTP explicit port", 8080, parsed.port)
    AssertEqual("HTTP request path", "/path", parsed.path)
    AssertEqual("HTTP rejects HTTPS", true, ParseHttpUrl("https://example.invalid/path") = invalid)
    AssertEqual("range digits", true, IsDigitsOnly("12345"))
    AssertEqual("range invalid digits", false, IsDigitsOnly("12a45"))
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
