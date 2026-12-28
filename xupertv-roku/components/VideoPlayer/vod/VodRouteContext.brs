function ResolveVodRouteContext(routeIndex as Integer, routeContexts as Dynamic, defaultContext as Dynamic) as Dynamic
    if routeContexts <> invalid and routeIndex < routeContexts.Count()
        routeContext = routeContexts[routeIndex]
        if routeContext <> invalid then return routeContext
    end if
    return defaultContext
end function
