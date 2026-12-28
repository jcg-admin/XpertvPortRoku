function ResolveVodRouteContext(routeIndex as Integer, routeContexts as Dynamic, defaultContext as Dynamic) as Dynamic
    if routeContexts <> invalid and routeIndex < routeContexts.Count()
        routeContext = routeContexts[routeIndex]
        if routeContext <> invalid then return routeContext
    end if
    return defaultContext
end function

function ResolveVodObservedFormat(observed as Dynamic, route as Object, fallback as Dynamic) as Dynamic
    if observed = invalid then return fallback
    ' Sólo la misma ruta del mismo intento conserva evidencia HTTP.
    if observed.generation <> route.generation or observed.attempt <> route.attempt then return fallback
    if observed.variant <> route.variant or observed.index <> route.index or observed.url <> route.url then return fallback
    return observed.format
end function
