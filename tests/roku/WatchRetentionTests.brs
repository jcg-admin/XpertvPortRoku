function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function RetentionRegistry() as Object
    return m.registry
end function
function RetentionExists(key as String) as Boolean
    return true
end function
function RetentionRead(key as String) as String
    return m.raw
end function
function RetentionWrite(key as String, value as String) as Boolean
    m.raw=value
    m.writes++
    return true
end function
function RetentionFlush() as Boolean
    return true
end function
sub Main()
    m.failures=0
    other="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    rows=[{contentId:"legacy",seriesId:"",position:12}]
    for i=1 to 10
        rows.Push({scope:other,contentId:"other"+i.ToStr(),seriesId:"",position:i+10})
    end for
    m.registry={raw:FormatJson(rows),writes:0,Exists:RetentionExists,Read:RetentionRead,Write:RetentionWrite,Flush:RetentionFlush}
    current={scope:CurrentWatchScope(),contentId:"current",seriesId:"",position:30}
    SaveVodWatchProgress(current,100,true)
    stored=ParseJson(m.registry.raw)
    check_value("Other contexts and unbound rows survive new progress",12,stored.Count())
    found=0
    for each record in stored
        if record.scope=other then found++
    end for
    check_value("All ten foreign progress records preserved",10,found)
    check_value("Current local progress remains visible",30,ReadVodWatchPosition("current",""))
    m.registry.raw="{}"
    before=m.registry.writes
    SaveVodWatchProgress(current,120,true)
    check_value("Corrupt registry is never overwritten",before,m.registry.writes)
    check_value("Corrupt bytes remain available for recovery",true,m.registry.raw="{}")
    rows=[]
    for i=1 to 10
        rows.Push({scope:CurrentWatchScope(),contentId:"own"+i.ToStr(),seriesId:"",position:i+10})
    end for
    rows.Push({scope:other,contentId:"foreign",seriesId:"",position:55})
    m.registry.raw=FormatJson(rows)
    SaveVodWatchProgress(current,140,true)
    stored=ParseJson(m.registry.raw)
    count=0
    found=0
    for each record in stored
        if record.scope=CurrentWatchScope() then count++
        if record.scope=other then found++
    end for
    check_value("Only active local context is bounded to ten records",10,count)
    check_value("Foreign record survives active retention",1,found)
    print "FAILURES=";m.failures
end sub
