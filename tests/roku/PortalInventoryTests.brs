' Las operaciones y el registro se simulan; no se construyen conexiones.
function v4a21() as Object
    return m.fixtureConfig
end function
function Api_PreferredPortalHost() as String
    return m.fixturePreferred
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function CountDisposition(rows as Object, value as String) as Integer
    total = 0
    for each row in rows
        if row.disposition = value then total = total + 1
    end for
    return total
end function
sub Main()
    m.failures = 0
    m.fixturePreferred = ""
    m.fixtureConfig = {ops:{columns:{path:"/getNextColumns"}}}
    inventory = FixtureInventory()
    domains = {}
    for each row in inventory
        domains[row.host] = true
    end for
    check_value("Twelve distinct inventory hosts", 12, domains.Count())
    check_value("Windows candidates stay disabled", 2, CountDisposition(inventory, "candidate_only"))
    check_value("Legacy defaults remain ten", 10, Api_PortalHosts().Count())
    check_value("Unconfigured candidates cannot be routed", 10, Api_BuildPortalUrls("columns", m.fixtureConfig).Count())
    config = {base:"https://other.invalid/api/portalCore",
              hosts:["two.invalid", "TWO.invalid", " one.invalid ", "198.51.100.5", "unsafe.invalid/path", "two.invalid@other.invalid"],
              ops:{columns:{path:"/getNextColumns"}}}
    m.fixtureConfig = config
    m.fixturePreferred = " ONE.INVALID "
    routes = Api_BuildPortalUrls("columns", config)
    check_value("Active list rejects unsafe and duplicate hostnames", 2, routes.Count())
    check_value("Authorized remembered host has priority", "https://one.invalid/api/portalCore/getNextColumns", routes[0])
    check_value("Only another authorized fallback remains", "https://two.invalid/api/portalCore/getNextColumns", routes[1])
    m.fixturePreferred = "other.invalid"
    check_value("Retired preference and unlisted base are ignored", "https://two.invalid/api/portalCore/getNextColumns", Api_BuildPortalUrls("columns", config)[0])
    config.hosts = ["vgwbm.uwfyobivh.com"]
    check_value("Explicit authorized selection can admit a candidate", 1, Api_BuildPortalUrls("columns", config).Count())
    malformed = ParseJSON("{""hosts"":null,""ops"":{""columns"":{""path"":""/getNextColumns""}}}")
    check_value("Explicit null allowlist does not enable defaults", 0, Api_BuildPortalUrls("columns", malformed).Count())
    config.hosts = []
    check_value("Explicit empty allowlist does not enable defaults", 0, Api_BuildPortalUrls("columns", config).Count())
    m.fixtureConfig = {hosts:["other.invalid"],ops:{columns:{path:"/getNextColumns"}}}
    config = {hosts:["two.invalid"],ops:{columns:{path:"/getNextColumns"}}}
    check_value("Request uses passed configuration rather than ambient config", "https://two.invalid/api/portalCore/getNextColumns", Api_BuildPortalUrls("columns", config)[0])
    print "FAILURES=";m.failures
end sub
