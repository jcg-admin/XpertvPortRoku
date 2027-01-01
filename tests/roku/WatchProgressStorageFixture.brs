function CurrentWatchScope() as Dynamic
    m.registry.scopeReads++
    if m.registry.mode = "scope-before-snapshot" and m.registry.scopeReads = 2
        m.registry.scope = m.registry.otherScope
    end if
    return m.registry.scope
end function
function FakeWatchRegistry() as Object
    return m.registry
end function
function ReserveWatchStorageGuard() as Boolean
    m.guard = true
    return true
end function
function RegistryExists(key as String) as Boolean
    return m.present
end function
function RegistryRead(key as String) as String
    m.reads++
    if m.mode = "before-write" and m.reads = 2 then m.raw = "foreign"
    if m.mode = "scope-read" then m.scope = m.otherScope
    return m.raw
end function
function RegistryWrite(key as String, raw as String) as Boolean
    m.writes++
    if m.writes = 2 and m.mode = "rollback-fails" then return false
    m.raw = raw
    m.present = true
    if m.writes = 1
        if m.mode = "scope-write" or m.mode = "rollback-fails" then m.scope = m.otherScope
        if m.mode = "foreign-write" then m.raw = "foreign"
        if m.mode = "partial-write" then return false
    end if
    return true
end function
function RegistryDelete(key as String) as Boolean
    m.deletes++
    m.present = false
    m.raw = ""
    return true
end function
function RegistryFlush() as Boolean
    m.flushes++
    if m.flushes = 1
        if m.mode = "scope-flush" then m.scope = m.otherScope
        if m.mode = "failed-flush" then return false
    end if
    return true
end function
function NewProgressRegistry(mode as String, exists as Boolean, prior as String) as Object
    scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    other = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    return {mode:mode,scope:scope,otherScope:other,present:exists,raw:prior,reads:0,scopeReads:0,writes:0,deletes:0,flushes:0,Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Delete:RegistryDelete,Flush:RegistryFlush}
end function
sub Main()
    m.failures = 0
    prior = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""old"",""seriesId"":"""",""position"":10}]"
    for each mode in ["normal","scope-write","scope-flush","failed-flush","partial-write","foreign-write","before-write","rollback-fails","new-scope-write"]
        exists = mode <> "new-scope-write"
        actualMode = mode
        if mode = "new-scope-write" then actualMode = "scope-write"
        m.registry = NewProgressRegistry(actualMode,exists,prior)
        if not exists then m.registry.raw = ""
        m.guard = false
        progress = {scope:m.registry.scope,contentId:"new",seriesId:"",position:20}
        result = WriteVodWatchRecord(progress)
        if mode = "normal"
            check_value("Normal write confirmed",true,result)
            check_value("Normal write retains title", "new",ParseJson(m.registry.raw)[0].contentId)
        else if mode = "foreign-write" or mode = "before-write"
            check_value(mode+" rejects changed storage",false,result)
            check_value(mode+" preserves foreign data","foreign",m.registry.raw)
            if mode = "before-write" then check_value("No stale write",0,m.registry.writes)
        else if mode = "rollback-fails"
            check_value("Failed restoration is rejected",false,result)
            check_value("Uncertain storage is guarded",true,m.guard)
        else if mode = "new-scope-write"
            check_value("New key cannot survive scope retirement",false,result)
            check_value("New key removed on rollback",false,m.registry.present)
        else
            check_value(mode+" rejects unconfirmed write",false,result)
            check_value(mode+" restores original",prior,m.registry.raw)
            check_value(mode+" restores without guard",false,m.guard)
        end if
    end for
    m.registry = NewProgressRegistry("normal",true,prior)
    rows = ReadVodWatchSnapshot()
    check_value("Stable snapshot returns its exact scoped record",true,rows.Count()=1 and rows[0].contentId="old")
    m.registry = NewProgressRegistry("scope-read",true,prior)
    rows = ReadVodWatchSnapshot()
    check_value("Snapshot discarded when registry read retires context",0,rows.Count())
    check_value("Retired snapshot never mutates storage",true,m.registry.raw=prior and m.registry.writes=0)
    m.registry = NewProgressRegistry("scope-before-snapshot",true,prior)
    foreignRow = {scope:m.registry.otherScope,contentId:"old",seriesId:"",position:10}
    m.registry.raw = FormatJson([foreignRow])
    request = {mode:"resume",scope:m.registry.scope,contentId:"old",seriesId:"",position:10}
    check_value("Resume request cannot inherit successor record with identical title and position",0,ResolveExplicitVodResume(request,"old",""))
    check_value("Rejected resume leaves successor record unchanged",true,ParseJson(m.registry.raw)[0].scope=m.registry.otherScope and m.registry.writes=0)
    m.registry = NewProgressRegistry("normal",true,prior)
    request.scope=m.registry.scope
    check_value("Stable resume retains exact effective position",10,ResolveExplicitVodResume(request,"old",""))
    print "FAILURES=";m.failures
end sub
