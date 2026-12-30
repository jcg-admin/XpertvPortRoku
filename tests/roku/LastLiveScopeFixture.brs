function CurrentWatchScope() as Dynamic
    return m.scope
end function
function LiveProviderId() as String
    return "provider"
end function
function RegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegistryRead(key as String) as String
    return m.data[key]
end function
function RegistryWrite(key as String, value as String) as Boolean
    m.data[key] = value
    m.writes++
    return true
end function
function RegistryFlush() as Boolean
    return true
end function
function FakeRegistry() as Object
    return m.registry
end function
sub ArrangeRecord(scope as Dynamic, categoryId as String, channelCode as String)
    m.pendingLiveSave = {scope:scope,provider:"provider",categoryId:categoryId,categoryName:"Sports",channelId:"shared",channelCode:channelCode,apiId:"shared",protected:false}
    m.catIdx=0
end sub
sub Main()
    m.failures=0
    a="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    legacy=FormatJson({provider:"provider",categoryId:"5",channelId:"legacy"})
    m.registry={data:{lastLive:legacy},writes:0,Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush}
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
    print "FAILURES=";m.failures
end sub
