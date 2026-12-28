function SafeStr(value as Dynamic) as String
    if Type(value) = "String" then return value
    return ""
end function
function v4a21() as Dynamic
    return invalid
end function
function Api_PreferredPortalHost() as String
    m.reads = m.reads + 1
    return "remembered.invalid"
end function
sub Main()
    m.failures = 0
    m.reads = 0
    config = {base:"https://primary.invalid/api/", hosts:["primary.invalid", "remembered.invalid"], ops:{columns:{path:"/columns"}}}
    planner = {compute: Api_PlanPortalUrls}
    if Type(planner.compute) <> "Function"
        check_value("Explicitly supplied preference has a callable planner", true, false)
    else
        planned = planner.compute("columns", config, "primary.invalid")
        check_value("Planner uses supplied preference without reading registry", "https://primary.invalid/api/columns|0", planned[0] + "|" + m.reads.ToStr())
        planned = planner.compute("columns", config, "outside.invalid")
        check_value("Planner rejects an unlisted preference", "https://primary.invalid/api/columns", planned[0])
    end if
    wrapped = Api_BuildPortalUrls("columns", config)
    check_value("Compatible wrapper still reads preference exactly once", "https://remembered.invalid/api/columns|1", wrapped[0] + "|" + m.reads.ToStr())
    unsupported = Api_BuildPortalUrls("unknown", config)
    check_value("Unsupported operation returns without reading preference", "0|1", unsupported.Count().ToStr() + "|" + m.reads.ToStr())
    print "FAILURES=";m.failures
end sub
