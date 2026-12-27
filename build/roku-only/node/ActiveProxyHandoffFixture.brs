sub IgnoreProxyRemoval(field as String)
end sub
function PROXY_PORT() as Integer
    return 8765
end function
function SameProxy(other as Object) as Boolean
    return m.tag = other.tag
end function
function EventNode() as Object
    return m.node
end function
function EventValue() as Dynamic
    return m.value
end function
function Notice(node as Object, value as Dynamic) as Object
    return {node:node,value:value,GetRoSGNode:EventNode,GetData:EventValue}
end function
sub PlayUrl(url as String, context as Object)
    m.launches.Push({url:url,context:context.fixture})
end sub
sub Main()
    m.failures = 0
    m.liveGen = 11
    m.lastDirectUrl = "synthetic-direct-url"
    m.streamHeaders = {fixture:"existing-source-context"}
    m.launches = []
    former = {tag:"retired",generation:11,control:"RUN",IsSameNode:SameProxy,UnobserveField:IgnoreProxyRemoval}
    m.proxyTask = former
    OnProxyError(Notice(former,"socket_bind_failed"))
    check_value("Terminal proxy fallback relinquishes ownership before retry", true, m.proxyTask = invalid and former.control = "STOP")
    OnProxyReady(Notice(former,true))
    OnProxyError(Notice(former,"socket_bind_failed"))
    check_value("Duplicate retired callbacks cannot interrupt direct playback", 1, m.launches.Count())
    check_value("Direct playback keeps its prior URL and context", "synthetic-direct-url:existing-source-context", m.launches[0].url + ":" + m.launches[0].context)
    current = {tag:"current",generation:11,control:"RUN",IsSameNode:SameProxy,UnobserveField:IgnoreProxyRemoval}
    m.proxyTask = current
    m.launches = []
    OnProxyReady(Notice(current,true))
    check_value("New proxy owner can still start its own route", 1, m.launches.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
