function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

function Api_PreferredPortalHost() as String
    return ""
end function

sub Main()
    m.failures = 0
    config = {hosts: ["portal.invalid"], ops: {columns: {path: "/columns"}}}
    config.base = "HTTPS://portal.invalid/api/portalCore/"
    check_value("A trailing base separator does not change the endpoint", "https://portal.invalid/api/portalCore/columns", Api_BuildPortalUrls("columns", config)[0])
    config.base = "https://portal.invalid/"
    check_value("An explicit root base retains a root endpoint", "https://portal.invalid/columns", Api_BuildPortalUrls("columns", config)[0])
    config.base = "https://portal.invalid"
    check_value("An omitted base path retains the default endpoint", "https://portal.invalid/api/portalCore/columns", Api_BuildPortalUrls("columns", config)[0])
    print "FAILURES=";m.failures
end sub
