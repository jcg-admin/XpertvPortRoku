function CurrentWatchScope() as Dynamic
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
    return {mode:mode,scope:scope,otherScope:other,present:exists,raw:prior,reads:0,writes:0,deletes:0,flushes:0,Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Delete:RegistryDelete,Flush:RegistryFlush}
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
    print "FAILURES=";m.failures
end sub
