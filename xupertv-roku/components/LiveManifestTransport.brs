sub StartLive(url as String, headers as Object, fbUrls = invalid as Dynamic, fbHeaders = invalid as Dynamic)
    RetireProxyForVod()
    m.lastDirectUrl = url
    m.streamHeaders = headers
    m.proxyTask = createObject("roSGNode", "ManifestProxy")
    m.proxyTask.generation = m.liveGen
    m.proxyTask.ObserveField("ready", "OnProxyReady")
    m.proxyTask.ObserveField("error", "OnProxyError")
    m.proxyTask.srcUrl  = url
    m.proxyTask.headers = headers
    if fbUrls <> invalid then m.proxyTask.fallbackUrls = fbUrls
    if fbHeaders <> invalid then m.proxyTask.fallbackHeaders = fbHeaders
    m.proxyTask.control = "RUN"
end sub
sub OnProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if m.proxyTask = invalid then return
    if not src.isSameNode(m.proxyTask) then return
    if src.generation <> m.liveGen then return
    if event.GetData() <> true then return
    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"
    PlayUrl(url, m.streamHeaders)
end sub
sub OnProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if m.proxyTask = invalid then return
    if not src.isSameNode(m.proxyTask) then return
    if src.generation <> m.liveGen then return
    if m.lastDirectUrl <> invalid and m.lastDirectUrl <> ""
        directUrl = m.lastDirectUrl
        directHeaders = m.streamHeaders
        RetireProxyForVod()
        PlayUrl(directUrl, directHeaders)
    end if
end sub
sub RetireProxyForVod()
    proxyOwner = m.proxyTask
    m.proxyTask = invalid
    if proxyOwner = invalid then return
    proxyOwner.UnobserveField("ready")
    proxyOwner.UnobserveField("error")
    proxyOwner.control = "STOP"
end sub
