sub StartLive(url as String, headers as Object, fbUrls = invalid as Dynamic, fbHeaders = invalid as Dynamic)
    RetireProxyForVod()
    m.lastDirectUrl = url
    m.streamHeaders = headers
    if StreamFormatForUrl(url, "") = "dash"
        PlayUrl(url, headers, true, "dash")
        return
    end if
    proxy = createObject("roSGNode", "ManifestProxy")
    if proxy <> invalid
        proxy.generation = m.liveGen
        if proxy.ObserveField("ready", "OnProxyReady")
            if proxy.ObserveField("error", "OnProxyError")
                proxy.srcUrl = url
                proxy.headers = headers
                if fbUrls <> invalid then proxy.fallbackUrls = fbUrls
                if fbHeaders <> invalid then proxy.fallbackHeaders = fbHeaders
                m.proxyTask = proxy
                proxy.control = "RUN"
                return
            end if
            proxy.UnobserveField("ready")
        end if
    end if
    PlayUrl(url, headers)
end sub
sub OnProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if m.proxyTask = invalid then return
    if not src.isSameNode(m.proxyTask) then return
    if src.generation <> m.liveGen then return
    if event.GetData() <> true then return
    ' Una notificación en cola no revoca una falla ya visible del proxy.
    if src.error <> invalid and src.error <> "" then return
    if m.liveProxyOpened = true then return
    m.liveProxyOpened = true
    PlayUrl(LiveProxyPlaybackUrl(), m.streamHeaders)
end sub
function LiveProxyPlaybackUrl() as String
    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"
    return url
end function
sub OnProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if m.proxyTask = invalid then return
    if not src.isSameNode(m.proxyTask) then return
    if src.generation <> m.liveGen then return
    directUrl = m.lastDirectUrl
    directHeaders = m.streamHeaders
    request = src.coldNativeRequest
    if request <> invalid and request.url <> invalid and request.url <> ""
        directUrl = request.url
        directHeaders = request.headers
        ' La entrega nativa ya intenta esta fuente; retira sólo el par inequívoco.
        if m.liveBackupUrls <> invalid and m.liveBackupHeaders <> invalid
            if m.liveBackupUrls.Count() = m.liveBackupHeaders.Count()
                matchIndex = -1
                matchCount = 0
                for i = 0 to m.liveBackupUrls.Count() - 1
                    if m.liveBackupUrls[i] = directUrl
                        matchIndex = i
                        matchCount = matchCount + 1
                    end if
                end for
                if matchCount = 1
                    queuedHeaders = m.liveBackupHeaders[matchIndex]
                    if Type(queuedHeaders) = "roAssociativeArray" and Type(directHeaders) = "roAssociativeArray"
                        sameHeaders = queuedHeaders.Count() = directHeaders.Count()
                        for each key in directHeaders
                            queuedValue = queuedHeaders[key]
                            directValue = directHeaders[key]
                            if Type(queuedValue) <> "String" or Type(directValue) <> "String" or queuedValue <> directValue
                                sameHeaders = false
                                exit for
                            end if
                        end for
                        if sameHeaders
                            m.liveBackupUrls.Delete(matchIndex)
                            m.liveBackupHeaders.Delete(matchIndex)
                        end if
                    end if
                end if
            end if
        end if
    end if
    if directUrl <> invalid and directUrl <> ""
        RetireProxyForVod()
        PlayUrl(directUrl, directHeaders)
    end if
end sub
sub RetireProxyForVod()
    proxyOwner = m.proxyTask
    m.proxyTask = invalid
    m.liveProxyOpened = false
    if proxyOwner = invalid then return
    proxyOwner.UnobserveField("ready")
    proxyOwner.UnobserveField("error")
    proxyOwner.control = "STOP"
end sub
