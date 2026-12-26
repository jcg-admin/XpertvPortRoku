function matches_live_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function proxy_node() as Object
    return m.node
end function
function proxy_ready() as Boolean
    return true
end function
sub PlayUrl(url as String, headers as Object)
    m.launched.Push(url)
end sub
sub Main()
    m.failures = 0
    m.launched = []
    m.liveGen = 4
    m.streamHeaders = {}
    m.proxyTask = {id:"proxy", generation:4,isSameNode:matches_live_proxy}
    OnProxyReady({GetRoSGNode:proxy_node,GetData:proxy_ready,node:m.proxyTask})
    check_value("Listener readiness requests local playback", 1, m.launched.Count())
    check_value("Listener readiness did not seek a manifest yet", invalid, _brs_.testData.urls)
    reset_window()
    m.origin = "http://origin.invalid/live.m3u8"
    alt = "http://alternate.invalid/live.m3u8"
    m.candUrls = [m.origin,alt]
    m.candHeaders = [{Origin:"primary"},{Origin:"alternate"}]
    m.candIdx = 0
    fixture = _brs_.testData
    fixture.urls = []
    fixture.headers = []
    fixture.primary = m.origin
    nl = Chr(10)
    fixture.first = "#EXTM3U" + nl + "#EXT-X-TARGETDURATION:2" + nl
    fixture.backup = fixture.first + "#EXT-X-MEDIA-SEQUENCE:7" + nl + "#EXTINF:2," + nl + "alternate.ts" + nl
    _brs_.mockComponent("roUrlTransfer", {
        SetUrl: record_manifest_url
        SetCertificatesFile: skip_certificate
        InitClientCertificates: skip_initialization
        AddHeader: record_manifest_header
        SetMinimumTransferRate: skip_transfer_rate
        GetToString: read_manifest_response
    })
    result = AccumulateAndBuild()
    check_value("Header-only origin does not prevent alternate request", 4, fixture.urls.Count())
    check_value("First playable window comes from alternate", true, Instr(1,result,"alternate.ts") > 0)
    check_value("Alternate becomes active only with usable media", 1, m.candIdx)
    check_value("Window readiness does not synthesize a playing callback", 1, m.launched.Count())
    _brs_.resetMocks()
    print "FAILURES="; m.failures.ToStr()
end sub
