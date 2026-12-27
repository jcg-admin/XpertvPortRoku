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

function Api_PortalHosts() as Object
    return m.hosts
end function

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

sub Main()
    m.failures = 0
    m.hosts = ["first.invalid", "second.invalid"]
    m.registry = {Exists:FixtureExists, Read:FixtureRead, Write:FixtureWrite,
        Delete:FixtureDelete, Flush:FixtureFlush, writes:0, deletes:0, flushes:0,
        values:{portal_host:"first.invalid", other_setting:"preserved"}}

    Api_SavePreferredPortalHost(" SECOND.INVALID ")
    check_value("Allowed origin replaces previous preference durably", true, Api_PreferredPortalHost() = "second.invalid" and m.registry.writes = 1 and m.registry.flushes = 1)
    Api_SavePreferredPortalHost("Second.Invalid")
    check_value("Equivalent preferred origin is idempotent", true, m.registry.writes = 1 and m.registry.flushes = 1)
    m.hosts = ["first.invalid"]
    Api_SavePreferredPortalHost("second.invalid")
    check_value("Removed origin cannot cause a persistence write", true, m.registry.writes = 1 and m.registry.flushes = 1)
    Api_ClearPreferredPortalHost()
    check_value("Clear deletes and flushes only the preferred origin", true, Api_PreferredPortalHost() = "" and m.registry.values.other_setting = "preserved" and m.registry.deletes = 1 and m.registry.flushes = 2)
    Api_ClearPreferredPortalHost()
    check_value("Repeated clear does not write or flush", true, m.registry.deletes = 1 and m.registry.flushes = 2)
    Api_SavePreferredPortalHost("FIRST.INVALID")
    check_value("Allowed origin can be selected again after clear", true, Api_PreferredPortalHost() = "first.invalid" and m.registry.writes = 2 and m.registry.flushes = 3)
    print "FAILURES=";m.failures
end sub
