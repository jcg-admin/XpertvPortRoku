function CurrentWatchScope() as Dynamic
    if GetGlobalAA().fixtureScope <> invalid then return GetGlobalAA().fixtureScope
    return m.scope
end function
function LiveProviderId() as String
    return "provider"
end function
function RegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegistryRead(key as String) as String
    value = m.data[key]
    if m.replaceAfterRead <> invalid
        m.data[key] = m.replaceAfterRead
        m.replaceAfterRead = invalid
    end if
    return value
end function
function RegistryWrite(key as String, value as String) as Boolean
    m.writes++
    if m.rejectRestore = true and m.writes >= m.rejectRestoreAt then return false
    m.data[key] = value
    if m.changeScopeOnWrite = true then
        m.changeScopeOnWrite = false
        GetGlobalAA().fixtureScope = GetGlobalAA().successorScope
    end if
    if m.failWrite = true
        m.failWrite = false
        return false
    end if
    return true
end function
function RegistryFlush() as Boolean
    m.flushes++
    if m.failFlush = true
        m.failFlush = false
        return false
    end if
    if m.replaceOnFlush <> invalid
        m.data.lastLiveScopedV1 = m.replaceOnFlush
        m.replaceOnFlush = invalid
    end if
    if m.corruptOnFlush = true
        m.corruptOnFlush = false
        m.data.lastLiveScopedV1 = "[]"
    end if
    return true
end function
function RegistryDelete(key as String) as Boolean
    if m.rejectRestore = true then return false
    m.data.Delete(key)
    return true
end function
function FakeRegistry() as Object
    return m.registry
end function
sub ArrangeRecord(scope as Dynamic, categoryId as String, channelCode as String)
    m.pendingLiveSave = {scope:scope,provider:"provider",categoryId:categoryId,categoryName:"Sports",channelId:"shared",channelCode:channelCode,apiId:"shared",protected:false}
    m.catIdx=0
end sub
function IsCatAdult(category as Object) as Boolean
    return category.adult = true
end function
function IsFavCat(category as Object) as Boolean
    return category.id = -99
end function
function GetCatId(category as Object) as Integer
    return category.id
end function
function LiveStableId(item as Object) as String
    return item.id
end function
function IsLocked(item as Object) as Boolean
    return item.locked = true
end function
sub StartLiveCategory(idx as Integer)
    m.catIdx = idx
end sub
sub RenderGrid()
end sub
sub ReopenScopedStartup()
    m.startupActive = true
    m.startupRecord = LastLiveLoad()
    m.categories = [{id:7,name:"Sports"},{id:9,name:"Sports alternate"}]
    m.favList = []
    m.catIdx = -1
    BeginLiveStartup()
    m.items = [{id:"available",channelCode:"available-code"},{id:"shared",channelCode:"shared-code"}]
end sub
sub Main()
    m.failures=0
    a="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    legacy=FormatJson({provider:"provider",categoryId:"5",channelId:"legacy"})
    m.registry={data:{lastLive:legacy},writes:0,flushes:0,Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,Delete:RegistryDelete}
    m.scope=a
    check_value("Unbound legacy last channel is not restored", invalid, LastLiveLoad())
    ArrangeRecord(a,"7","channel-a")
    SavePendingLive()
    first=LastLiveLoad()
    check_value("Confirmed first account restores exact identity", true, first<>invalid and first.categoryId="7" and first.channelCode="channel-a")
    m.scope=b
    check_value("Cold second account cannot restore first account channel", invalid, LastLiveLoad())
    ArrangeRecord(a,"8","late-a")
    SavePendingLive()
    check_value("Old pending account cannot write under successor", 1, m.registry.writes)
    ArrangeRecord(b,"9","channel-b")
    SavePendingLive()
    second=LastLiveLoad()
    check_value("Second account same channel ID has independent category", true, second<>invalid and second.categoryId="9" and second.channelCode="channel-b")
    m.scope=a
    first=LastLiveLoad()
    check_value("Cold return to first account restores its own category", true, first<>invalid and first.categoryId="7")
    check_value("Old provider-only bytes remain untouched", legacy, m.registry.data.lastLive)
    ArrangeRecord(a,"10","channel-a")
    m.pendingLiveSave.protected=true
    SavePendingLive()
    check_value("Protected row never changes persisted channel", 2, m.registry.writes)
    m.scope=invalid
    ArrangeRecord(a,"10","late")
    SavePendingLive()
    check_value("Logout denies both restore and old pending save", true, LastLiveLoad()=invalid and m.registry.writes=2)
    m.scope=b
    ReopenScopedStartup()
    check_value("Cold second account startup chooses only its retained category and channel", true, m.categories[m.catIdx].id=9 and FindStartupChannel()=1)
    m.scope=a
    ReopenScopedStartup()
    check_value("Cold first account startup selects its own category despite same channel ID", true, m.categories[m.catIdx].id=7 and FindStartupChannel()=1)
    m.registry.data.lastLiveScopedV1 = FormatJson([{scope:a,provider:"provider",categoryId:"7",channelId:"shared",channelCode:"a",protected:false},{scope:a,provider:"provider",categoryId:"8",channelId:"shared",channelCode:"b",protected:false}])
    corrupt=m.registry.data.lastLiveScopedV1
    check_value("Ambiguous account records cannot restore", invalid, LastLiveLoad())
    ArrangeRecord(a,"11","channel-a")
    SavePendingLive()
    check_value("Ambiguous persisted records remain untouched", corrupt, m.registry.data.lastLiveScopedV1)
    if TestFailedStorage() then CheckFailedStorage(a,b,legacy)
    if TestStorageOwner() then CheckStorageOwner(a,b,legacy)
    print "FAILURES=";m.failures
end sub

sub HistoryAdd(item as Object, kind as String, confirmed=false as Boolean)
    m.historyCalls++
end sub
sub PrepareStorage(scope as String, legacy as String)
    GetGlobalAA().fixtureScope = invalid
    m.scope=scope
    m.registry={data:{lastLive:legacy},writes:0,flushes:0,Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,Delete:RegistryDelete}
    m.lastSavedSignature=""
    m.lastLivePersistenceSuspended=false
    m.startupRecord=invalid
    m.historyCalls=0
end sub
sub ArrangeStorage(scope as String, code as String)
    ArrangeRecord(scope,"7",code)
    m.pendingLiveSave.historyItem={id:"shared",channelCode:code}
end sub
sub CheckFailedStorage(a as String,b as String,legacy as String)
    PrepareStorage(a,legacy)
    ArrangeStorage(a,"first")
    SavePendingLive()
    raw=m.registry.data.lastLiveScopedV1
    sig=m.lastSavedSignature
    ArrangeStorage(a,"second")
    m.registry.failFlush=true
    SavePendingLive()
    loaded=LastLiveLoad()
    check_value("Failed flush restores exact old singleton and confirmed marker",true,m.registry.data.lastLiveScopedV1=raw and loaded<>invalid and loaded.channelCode="first" and m.startupRecord.channelCode="first" and m.lastSavedSignature=sig and m.historyCalls=1)
    ArrangeStorage(a,"second")
    SavePendingLive()
    check_value("Later actual confirmation retries from restored record",true,LastLiveLoad().channelCode="second" and m.historyCalls=2)
    PrepareStorage(a,legacy)
    ArrangeStorage(a,"first")
    m.registry.failFlush=true
    SavePendingLive()
    check_value("Failed first flush restores absent key",true,not m.registry.Exists("lastLiveScopedV1") and LastLiveLoad()=invalid and m.historyCalls=0)
    PrepareStorage(a,legacy)
    ArrangeStorage(a,"first")
    SavePendingLive()
    raw=m.registry.data.lastLiveScopedV1
    ArrangeStorage(a,"second")
    m.registry.failWrite=true
    SavePendingLive()
    check_value("Write rejection after staging restores old bytes",true,m.registry.data.lastLiveScopedV1=raw and m.historyCalls=1)
    ArrangeStorage(a,"second")
    m.registry.corruptOnFlush=true
    SavePendingLive()
    if TestLegacyStorage()
        check_value("Readback mismatch restores old bytes",true,m.registry.data.lastLiveScopedV1=raw and m.historyCalls=1)
    else
        check_value("Readback mismatch preserves unowned bytes and suspends",true,m.registry.data.lastLiveScopedV1="[]" and LastLiveLoad()=invalid and m.historyCalls=1)
        m.lastLivePersistenceSuspended=false
        m.registry.data.lastLiveScopedV1=raw
    end if
    ArrangeStorage(a,"first")
    m.pendingLiveSave.historyItem.id="unrelated"
    SavePendingLive()
    check_value("Matching code but different stable ID cannot confirm history",1,m.historyCalls)
    PrepareStorage(a,legacy)
    ArrangeStorage(a,"first")
    SavePendingLive()
    raw=m.registry.data.lastLiveScopedV1
    ArrangeStorage(a,"second")
    m.registry.failFlush=true
    m.registry.rejectRestore=true
    m.registry.rejectRestoreAt=3
    SavePendingLive()
    check_value("Uncertain rollback denies restore and clears startup",true,LastLiveLoad()=invalid and m.startupRecord=invalid and m.historyCalls=1 and m.registry.flushes=2)
    writes=m.registry.writes
    ArrangeStorage(a,"third")
    SavePendingLive()
    check_value("Uncertain rollback suspends later writes",true,m.registry.writes=writes and LastLiveLoad()=invalid)
    PrepareStorage(a,legacy)
    ArrangeStorage(a,"first")
    SavePendingLive()
    raw=m.registry.data.lastLiveScopedV1
    ArrangeStorage(a,"second")
    GetGlobalAA().successorScope=b
    m.registry.changeScopeOnWrite=true
    SavePendingLive()
    check_value("Scope changes during write prohibit confirmation and restore bytes",true,m.registry.data.lastLiveScopedV1=raw and m.historyCalls=1 and LastLiveLoad()=invalid)
    GetGlobalAA().fixtureScope=invalid
end sub


sub CheckStorageOwner(a as String,b as String,legacy as String)
    PrepareStorage(a,legacy)
    ArrangeStorage(a,"first")
    SavePendingLive()
    prior = m.registry.data.lastLiveScopedV1
    replacement = FormatJson([{scope:a,provider:"provider",categoryId:"7",channelId:"shared",channelCode:"first",protected:false},{scope:b,provider:"provider",categoryId:"9",channelId:"shared",channelCode:"new-b",protected:false}])
    beforeWrites = m.registry.writes
    beforeFlushes = m.registry.flushes
    m.registry.replaceAfterRead = replacement
    ArrangeStorage(a,"next")
    SavePendingLive()
    check_value("Stale last channel mutation preserves concurrent owner",true,m.registry.data.lastLiveScopedV1=replacement and m.registry.writes=beforeWrites and m.registry.flushes=beforeFlushes and m.historyCalls=1)
    m.registry.data.lastLiveScopedV1=prior
    m.registry.replaceOnFlush=replacement
    beforeWrites=m.registry.writes
    beforeFlushes=m.registry.flushes
    ArrangeStorage(a,"next")
    SavePendingLive()
    check_value("Last channel flush conflict preserves replacement",true,m.registry.data.lastLiveScopedV1=replacement and m.registry.writes=beforeWrites+1 and m.registry.flushes=beforeFlushes+1)
    check_value("Last channel conflict withdraws recovery marker",true,LastLiveLoad()=invalid and m.startupRecord=invalid and m.lastSavedSignature="" and m.historyCalls=1)
    m.scope=b
    check_value("Last channel conflict cannot be reused by successor",invalid,LastLiveLoad())
    m.lastLivePersistenceSuspended=false
    loaded=LastLiveLoad()
    check_value("Fresh runtime reads only successor's last channel",true,loaded<>invalid and loaded.channelCode="new-b")
end sub
