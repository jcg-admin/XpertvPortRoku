function FixtureRegistry() as Object
    return m.registry
end function

function FixtureExists(key as String) as Boolean
    return m.values.DoesExist(key)
end function

function FixtureRead(key as String) as String
    return m.values[key]
end function

sub FixtureWrite(key as String, value as String)
    m.values[key] = value
    m.writes = m.writes + 1
end sub

sub FixtureDelete(key as String)
    m.values.Delete(key)
    m.deletes = m.deletes + 1
end sub

sub FixtureFlush()
    m.flushes = m.flushes + 1
end sub

function v4a21() as Object
    return m.routeConfig
end function
function Api_DefaultPortalHosts() as Object
    return ["default.invalid"]
end function

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

sub Main()
    m.failures = 0
    m.routeConfig = {hosts:["first.invalid", "second.invalid"], base:"https://first.invalid/api", ops:{columns:{path:"/columns"}}}
    m.registry = {Exists:FixtureExists, Read:FixtureRead, Write:FixtureWrite,
        Delete:FixtureDelete, Flush:FixtureFlush, writes:0, deletes:0, flushes:0,
        values:{portal_host:"first.invalid", other_setting:"preserved"}}

    Api_SavePreferredPortalHost(" SECOND.INVALID ")
    check_value("Allowed origin replaces previous preference durably", true, Api_PreferredPortalHost() = "second.invalid" and m.registry.writes = 1 and m.registry.flushes = 1)
    Api_SavePreferredPortalHost("Second.Invalid")
    check_value("Equivalent preferred origin is idempotent", true, m.registry.writes = 1 and m.registry.flushes = 1)
    check_value("Stored authorized origin is used before the base", "https://second.invalid/api/columns", Api_BuildPortalUrls("columns", m.routeConfig)[0])
    m.routeConfig.hosts = ["first.invalid"]
    afterChange = Api_BuildPortalUrls("columns", m.routeConfig)
    check_value("Updated allowlist excludes retained preference without writing storage", true, afterChange.Count() = 1 and afterChange[0] = "https://first.invalid/api/columns" and Api_PreferredPortalHost() = "second.invalid" and m.registry.writes = 1)
    m.routeConfig.hosts = []
    check_value("Explicitly empty allowlist does not use stored or default origin", 0, Api_BuildPortalUrls("columns", m.routeConfig).Count())
    m.routeConfig.hosts = ["first.invalid"]
    Api_SavePreferredPortalHost("second.invalid")
    check_value("Removed origin cannot cause a persistence write", true, m.registry.writes = 1 and m.registry.flushes = 1)
    Api_ClearPreferredPortalHost()
    check_value("Clear deletes and flushes only the preferred origin", true, Api_PreferredPortalHost() = "" and m.registry.values.other_setting = "preserved" and m.registry.deletes = 1 and m.registry.flushes = 2)
    Api_ClearPreferredPortalHost()
    check_value("Repeated clear does not write or flush", true, m.registry.deletes = 1 and m.registry.flushes = 2)
    separateConfig = {hosts:["replacement.invalid"], base:"https://first.invalid/api", ops:{columns:{path:"/columns"}}}
    check_value("After clear the supplied configuration remains authoritative", "https://replacement.invalid/api/columns", Api_BuildPortalUrls("columns", separateConfig)[0])
    Api_SavePreferredPortalHost("FIRST.INVALID")
    check_value("Allowed origin can be selected again after clear", true, Api_PreferredPortalHost() = "first.invalid" and m.registry.writes = 2 and m.registry.flushes = 3)
    print "FAILURES=";m.failures
end sub
