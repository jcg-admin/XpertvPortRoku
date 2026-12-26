function PROXY_PORT() as Integer
    return 8765
end function
function match_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function proxy_node() as Object
    return m.node
end function
function proxy_data() as Dynamic
    return m.data
end function
sub PlayUrl(url as String, headers as Object)
    m.routes.Push(url)
end sub
sub Main()
    m.failures = 0
    m.liveGen = 9
    m.lastDirectUrl = "http://primary.invalid/live.m3u8"
    m.streamHeaders = {}
    m.routes = []
    first = {id:"first", generation:9, control:"RUN", isSameNode:match_proxy}
    active = {id:"active", generation:9, control:"RUN", isSameNode:match_proxy}
    m.proxyTask = first
    ready = {GetRoSGNode:proxy_node, GetData:proxy_data, node:first, data:true}
    terminal = {GetRoSGNode:proxy_node, GetData:proxy_data, node:first, data:"master_hls_directo"}
    OnProxyReady(ready)
    check_value("Owned ready starts proxy route once", 1, m.routes.Count())
    OnProxyError(terminal)
    check_value("Terminal handoff starts direct route", m.lastDirectUrl, m.routes[1])
    check_value("Terminal task is stopped", "STOP", first.control)
    OnProxyError(terminal)
    OnProxyReady(ready)
    check_value("Retired terminal and ready callbacks cannot launch", 2, m.routes.Count())
    check_value("Last route remains the selected direct route", m.lastDirectUrl, m.routes.Peek())
    m.proxyTask = active
    before = m.routes.Count()
    OnProxyReady(ready)
    check_value("Old node cannot affect replacement in same generation", before, m.routes.Count())
    OnProxyReady({GetRoSGNode:proxy_node,GetData:proxy_data,node:active,data:true})
    check_value("Owned replacement can start proxy route", before + 1, m.routes.Count())
    print "FAILURES="; m.failures.ToStr()
end sub
