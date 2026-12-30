function FakeWatchRegistry() as Object
    return m.registry
end function
function ScopeExists(key as String) as Boolean
    return m.raw <> ""
end function
function ScopeRead(key as String) as String
    return m.raw
end function
function ScopeWrite(key as String, raw as String) as Boolean
    m.raw = raw
    m.writes++
    return true
end function
function ScopeFlush() as Boolean
    return true
end function
function v4a25() as Object
    return m.session
end function
function v4a26() as Boolean
    return m.sessionValid
end function
sub Main()
    m.failures = 0
    m.sessionValid = true
    m.registry = {raw:"[{""contentId"":""legacy"",""seriesId"":"""",""position"":12}]",writes:0,Exists:ScopeExists,Read:ScopeRead,Write:ScopeWrite,Flush:ScopeFlush}
    a = {userId:"fixture-a",portalCode:"provider"}
    b = {userId:"fixture-b",portalCode:"provider"}
    a.watchScope = WatchScopeDigest(WatchScopePair(a.portalCode,a.userId))
    b.watchScope = WatchScopeDigest(WatchScopePair(b.portalCode,b.userId))
    check_value("Different verified account pairs have distinct scopes", true, a.watchScope <> invalid and b.watchScope <> invalid and a.watchScope <> b.watchScope)
    check_value("Length-prefixed pair excludes concatenation collisions", true, WatchScopePair("ab","c") <> WatchScopePair("a","bc"))
    check_value("Inferred provider cannot acquire a scope", invalid, BuildVerifiedWatchScope({userId:"fixture-a"},"provider"))
    check_value("Ambiguous provider list cannot acquire a scope", invalid, BuildVerifiedWatchScope({userId:"fixture-a",portalCode:"provider",portalCodeList:[{portalCode:"other"}]},"provider"))
    m.session = a
    m.vodWatchAttemptScope = a.watchScope
    check_value("Legacy unbound row is not offered", invalid, ReadVodWatchPosition("legacy",""))
    p = {contentId:"same",seriesId:"",generation:1,attempt:1,position:40}
    ObserveVodWatchProgress(p,100)
    p.position = 41
    ObserveVodWatchProgress(p,101)
    check_value("First account reads its confirmed progress", 41, ReadVodWatchPosition("same",""))
    m.session = b
    check_value("Switch cannot reveal first account progress", invalid, ReadVodWatchPosition("same",""))
    p.position = 42
    ObserveVodWatchProgress(p,120)
    check_value("Late old attempt cannot populate new account", invalid, ReadVodWatchPosition("same",""))
    m.vodWatchAttemptScope = b.watchScope
    p.generation = 2
    p.position = 70
    ObserveVodWatchProgress(p,130)
    p.position = 71
    ObserveVodWatchProgress(p,131)
    check_value("Second account keeps independent same-title progress", 71, ReadVodWatchPosition("same",""))
    m.session = a
    check_value("Returning to first account retains its own row", 41, ReadVodWatchPosition("same",""))
    check_value("Unbound legacy row stays private and is not migrated", true, Instr(1,m.registry.raw,"legacy") > 0 and ReadVodWatchPosition("legacy","") = invalid)
    m.session = {userId:"fixture-b",portalCode:"provider",watchScope:a.watchScope}
    check_value("Copied marker cannot verify a changed account", invalid, ReadVodWatchPosition("same",""))
    m.session = a
    m.sessionValid = false
    check_value("Invalid session cannot read account rows", invalid, ReadVodWatchPosition("same",""))
    m.session = {}
    m.sessionValid = true
    check_value("Logout revokes access to earlier progress", invalid, ReadVodWatchPosition("same",""))
    check_value("Stored progress has no raw account identifiers", true, Instr(1,m.registry.raw,"fixture-a") = 0 and Instr(1,m.registry.raw,"fixture-b") = 0)
    print "FAILURES=";m.failures
end sub
