function v4a21() as Object
    return {}
end function
function Api_PreferredPortalHost() as String
    return m.preference
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub Main()
    m.failures = 0
    expected = ""
    for i = 1 to 10
        if expected <> "" then expected = expected + ","
        expected = expected + "fixture-" + i.ToStr() + ".invalid"
    end for
    check_value("Default runtime consumes authorized inventory order only", expected, Api_PortalHosts().Join(","))
    check_value("Explicit allowlist normalizes case and rejects invalid hosts", "two.invalid,one.invalid", Api_PortalHosts({hosts:[" TWO.invalid ", "two.invalid","one.invalid","unknown.invalid/path"]}).Join(","))
    config = {base:"https://one.invalid/base", hosts:["one.invalid", "two.invalid"],ops:{fixture:{path:"/operation"}}}
    m.preference = " TWO.INVALID "
    check_value("Allowed preference outranks allowed base", "https://two.invalid/base/operation", Api_BuildPortalUrls("fixture", config)[0])
    m.preference = "fixture-11.invalid"
    check_value("Unlisted remembered candidate never becomes active", "https://one.invalid/base/operation", Api_BuildPortalUrls("fixture", config)[0])
    check_value("Explicit empty configuration never restores defaults", 0, Api_PortalHosts({hosts:[]}).Count())
    check_value("Explicit authorized candidate is admitted as sole host", "fixture-11.invalid", Api_PortalHosts({hosts:["fixture-11.invalid"]}).Join(","))
    if m.checkBaseScheme = true
        config.base = "HtTpS://ONE.invalid/KeptPath"
        config.hosts = ["two.invalid", "one.invalid"]
        m.preference = "retired.invalid"
        routes = Api_BuildPortalUrls("fixture", config)
        check_value("Mixed HTTPS keeps allowed base before fallback when preference has retired", "https://one.invalid/KeptPath/operation", routes[0])
        check_value("Fallback keeps the same preserved path", "https://two.invalid/KeptPath/operation", routes[1])
        m.preference = "two.invalid"
        check_value("Allowed preference still takes priority over mixed HTTPS base", "https://two.invalid/KeptPath/operation", Api_BuildPortalUrls("fixture", config)[0])
        config.base = "https://one.invalid/kept/https://literal"
        check_value("Embedded scheme text is not stripped from the path", "/kept/https://literal", Api_BasePathOf(config.base))
        config.base = "hTtP://ONE.invalid"
        m.preference = ""
        check_value("Mixed HTTP base still composes HTTPS with the default path", "https://one.invalid/api/portalCore/operation", Api_BuildPortalUrls("fixture", config)[0])
    end if
    print "FAILURES=";m.failures
end sub
