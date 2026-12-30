function v4a25() as Object
    return m.session
end function
sub v4a23(session as Object)
    m.session=session
end sub
function v4a26() as Boolean
    return m.authorized
end function
function MigrationRegistry() as Object
    return m.registry
end function
function MigrationExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function MigrationRead(key as String) as String
    return m.data[key]
end function
function MigrationWrite(key as String, value as String) as Boolean
    if m.failKey = key
        m.failKey = ""
        return false
    end if
    m.data[key] = value
    return true
end function
function MigrationFlush() as Boolean
    return true
end function
sub Main()
    m.failures = 0
    m.authorized = true
    first = BuildVerifiedWatchScope({userId:"technical-one",portalCode:"provider"},"provider")
    second = BuildVerifiedWatchScope({userId:"technical-two",portalCode:"provider"},"provider")
    anonymous = BuildVerifiedWatchScope({portalCode:"provider"},"provider")
    check_value("Technical identifier rotation does not change local scope",true,first <> invalid and first = second)
    check_value("Explicit provider scope needs no user identity",true,anonymous <> invalid and anonymous = first)
    check_value("Default configured provider gains local scope",true,BuildVerifiedWatchScope({},"masnew") <> invalid)
    check_value("Unverified arbitrary inferred provider stays rejected",invalid,BuildVerifiedWatchScope({},"other"))
    check_value("Conflicting declared provider remains rejected",invalid,BuildVerifiedWatchScope({portalCode:"other"},"provider"))
    check_value("Malformed list is not accepted as default",invalid,BuildVerifiedWatchScope({portalCodeList:[{}]},"masnew"))
    check_value("Distinct configured providers never share data",true,first <> BuildVerifiedWatchScope({portalCode:"other"},"other"))
    m.session = {portalCode:"provider",watchScope:first}
    check_value("Authorized context works without interactive account",first,CurrentWatchScope())
    m.session.userId = "technical-two"
    check_value("Renewal does not strand local progress",first,CurrentWatchScope())
    m.session.portalCode = "other"
    check_value("Copied local marker cannot cross provider",invalid,CurrentWatchScope())
    m.session = {portalCode:"provider",userId:"technical-one",watchScope:WatchScopeDigest(WatchScopePair("provider","technical-one"))}
    check_value("Exact legacy binding remains readable until migration",m.session.watchScope,CurrentWatchScope())
    m.session.userId = "technical-two"
    check_value("Legacy binding cannot be silently reassigned",invalid,CurrentWatchScope())
    m.session = {portalCode:"provider",watchScope:first}
    m.authorized = false
    check_value("No persistence authority for retired technical context",invalid,CurrentWatchScope())
    m.authorized = true
    oldScope = WatchScopeDigest(WatchScopePair("provider","technical-one"))
    otherScope = BuildVerifiedWatchScope({portalCode:"other"},"other")
    m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
    history = [{_historyScope:oldScope,contentId:"one"},{_historyScope:otherScope,contentId:"two"},{contentId:"unbound"}]
    favorites = [{scope:oldScope,items:[{id:"favorite"}]}]
    live = [{scope:oldScope,provider:"provider",channelId:"one"}]
    progress = [{scope:oldScope,contentId:"one",position:42}]
    m.registry = {data:{historyScopedV1:FormatJson(history),favoritesScopedV1:FormatJson(favorites),lastLiveScopedV1:FormatJson(live),watchProgress:FormatJson(progress)},failKey:"",Exists:MigrationExists,Read:MigrationRead,Write:MigrationWrite,Flush:MigrationFlush}
    before = FormatJson(m.registry.data)
    m.registry.failKey = "favoritesScopedV1"
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Failed write restores all previous values",before,FormatJson(m.registry.data))
    check_value("Failure retains exact opaque retry context",oldScope,pending)
    m.session={portalCode:"provider",userId:"technical-two",watchScope:first,watchMigrationScope:pending}
    check_value("Unproven marker after identity rotation is not readable",invalid,CurrentWatchScope())
    RetryCachedWatchMigration()
    check_value("Unproven marker stays pending with records intact",true,m.session.watchMigrationScope=pending and FormatJson(m.registry.data)=before)
    m.session.userId="technical-one"
    check_value("Existing marker can recover with exact historical identity",oldScope,CurrentWatchScope())
    m.session.userId="technical-two"
    m.session.watchMigrationBinding = WatchMigrationBinding(pending, first)
    check_value("Renewed session retains readable prior scope while migration pending",oldScope,CurrentWatchScope())
    m.session.watchMigrationScope = otherScope
    check_value("Substituted pending marker cannot expose foreign scope",invalid,CurrentWatchScope())
    RetryCachedWatchMigration()
    check_value("Unbound pending marker cannot migrate foreign records",before,FormatJson(m.registry.data))
    m.session.watchMigrationScope = pending
    m.session.portalCode="other"
    check_value("Pending migration cannot cross provider",invalid,CurrentWatchScope())
    m.session.portalCode="provider"
    MigrateLegacyWatchContext("other",otherScope)
    check_value("Different provider cannot migrate legacy state",before,FormatJson(m.registry.data))
    RetryCachedWatchMigration()
    check_value("Cold retry clears pending and activates stable context",true,m.session.watchMigrationScope=invalid and m.session.watchMigrationBinding=invalid and CurrentWatchScope()=first)
    rows = ParseJson(m.registry.data.historyScopedV1)
    check_value("Migration rebinds exact proven history only",true,rows.Count()=3 and rows[0]._historyScope=first and rows[1]._historyScope=otherScope and rows[2]._historyScope=invalid)
    check_value("Favorites retained under stable local scope",true,ParseJson(m.registry.data.favoritesScopedV1)[0].scope=first)
    check_value("Last channel retains provider and identity",true,ParseJson(m.registry.data.lastLiveScopedV1)[0].provider="provider" and ParseJson(m.registry.data.lastLiveScopedV1)[0].scope=first)
    check_value("Playback progress retains exact measured position",true,ParseJson(m.registry.data.watchProgress)[0].scope=first and ParseJson(m.registry.data.watchProgress)[0].position=42)
    before = FormatJson(m.registry.data)
    MigrateLegacyWatchContext("provider",first)
    check_value("Migration is idempotent",before,FormatJson(m.registry.data))
    rows.Push({_historyScope:oldScope,contentId:"legacy"})
    m.registry.data.historyScopedV1 = FormatJson(rows)
    before = m.registry.data.historyScopedV1
    MigrateLegacyWatchContext("provider",first)
    check_value("Existing local destination never merges legacy rows",before,m.registry.data.historyScopedV1)
    check_value("Mixed source and destination requires conservative recovery",invalid,PlanLocalWatchMigration(before,"_historyScope",oldScope,first,"provider","historyScopedV1",32768))
    print "FAILURES="; m.failures
end sub
