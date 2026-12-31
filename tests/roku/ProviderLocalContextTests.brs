function v4a25() as Object
    ' La implementación lee una representación JSON independiente del registro.
    return ParseJson(FormatJson(m.session))
end function
function v4a23(session as Object) as Boolean
    if m.sessionSaveAttempts = invalid then m.sessionSaveAttempts = 0
    m.sessionSaveAttempts++
    if m.rejectSessionSave = true then return false
    m.session = session
    return true
end function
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
    m.writeCalls++
    for each attempt in m.failWriteAttempts
        if m.writeCalls = attempt then return false
    end for
    if m.failKey = key
        m.failKey = ""
        return false
    end if
    if m.lieWriteKey = key
        m.lieWriteKey = ""
        return true
    end if
    m.data[key] = value
    if m.writeReplaceKey <> invalid and m.writeReplaceKey <> ""
        m.data[m.writeReplaceKey] = m.writeReplaceValue
        m.writeReplaceKey = ""
    end if
    return true
end function
function MigrationFlush() as Boolean
    m.flushCalls++
    for each attempt in m.failFlushAttempts
        if m.flushCalls = attempt then return false
    end for
    if m.flushReplaceKey <> invalid and m.flushReplaceKey <> ""
        m.data[m.flushReplaceKey] = m.flushReplaceValue
        m.flushReplaceKey = ""
    end if
    m.durable = FormatJson(m.data)
    return true
end function
function MigrationGlobalHasField(field as String) as Boolean
    return m.DoesExist(field)
end function
function MigrationGlobalSetField(field as String,value as Dynamic) as Boolean
    if value = true and m.rejectTrue = true then return false
    if value = true and m.lieTrue = true then return true
    if value = false and m.rejectFalse = true then return false
    if value = true and m.guardReplaceKey <> invalid and m.guardReplaceKey <> ""
        m.registry.data[m.guardReplaceKey] = m.guardReplaceValue
        m.guardReplaceKey = ""
    end if
    m[field] = value
    return true
end function
function MigrationGlobalAddFields(fields as Object) as Boolean
    if m.rejectAdd = true then return false
    if m.lieAdd = true then return true
    for each field in fields
        m[field] = fields[field]
    end for
    return true
end function
sub ResetMigrationAttempt(history as Object,favorites as Object,live as Object,progress as Object)
    m.watchStorageUnavailable = false
    m.registry.data = {historyScopedV1:FormatJson(history),favoritesScopedV1:FormatJson(favorites),lastLiveScopedV1:FormatJson(live),watchProgress:FormatJson(progress)}
    m.registry.writeCalls = 0
    m.registry.flushCalls = 0
    m.registry.failKey = ""
    m.registry.failWriteAttempts = []
    m.registry.failFlushAttempts = []
    m.registry.lieWriteKey = ""
    m.registry.flushReplaceKey = ""
    m.registry.flushReplaceValue = ""
    m.registry.writeReplaceKey = ""
    m.registry.writeReplaceValue = ""
    m.registry.durable = FormatJson(m.registry.data)
end sub
sub Main()
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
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
    m.registry = {data:{historyScopedV1:FormatJson(history),favoritesScopedV1:FormatJson(favorites),lastLiveScopedV1:FormatJson(live),watchProgress:FormatJson(progress)},failKey:"",writeCalls:0,flushCalls:0,failWriteAttempts:[],failFlushAttempts:[],Exists:MigrationExists,Read:MigrationRead,Write:MigrationWrite,Flush:MigrationFlush}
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
    if CheckHistoryMigrationBoundary()
        migrated = PlanLocalWatchMigration(FormatJson([{_historyScope:oldScope,_homeContinueScope:oldScope,contentId:"same"}]),"_historyScope",oldScope,first,"provider","historyScopedV1",32768)
        check_value("Matching history continuation marker migrates with its owner",true,migrated <> invalid and ParseJson(migrated.encoded)[0]._homeContinueScope=first)
        check_value("Destination continuation marker cannot grant visibility",invalid,PlanLocalWatchMigration(FormatJson([{_historyScope:oldScope,_homeContinueScope:first,contentId:"conflicting"}]),"_historyScope",oldScope,first,"provider","historyScopedV1",32768))
        check_value("Foreign continuation marker cannot be reassigned",invalid,PlanLocalWatchMigration(FormatJson([{_historyScope:oldScope,_homeContinueScope:otherScope,contentId:"foreign"}]),"_historyScope",oldScope,first,"provider","historyScopedV1",32768))
        check_value("Unbound history with predecessor continuation marker is not migrated",invalid,PlanLocalWatchMigration(FormatJson([{_homeContinueScope:oldScope,contentId:"unbound"}]),"_historyScope",oldScope,first,"provider","historyScopedV1",32768))
        check_value("Foreign contradictory history stays intact and cannot grant local visibility",invalid,PlanLocalWatchMigration(FormatJson([{_historyScope:otherScope,_homeContinueScope:first,contentId:"foreign"}]),"_historyScope",oldScope,first,"provider","historyScopedV1",32768))
    end if
    ' Una segunda falla al restaurar no debe consolidar la migración parcial.
    m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
    m.registry.data = {historyScopedV1:FormatJson(history),favoritesScopedV1:FormatJson(favorites),lastLiveScopedV1:FormatJson(live),watchProgress:FormatJson(progress)}
    m.registry.writeCalls = 0
    m.registry.flushCalls = 0
    m.registry.failKey = ""
    m.registry.failWriteAttempts = [2,3]
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
    m.registry.failFlushAttempts = []
    m.registry.durable = FormatJson(m.registry.data)
    before = m.registry.durable
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Repeated rollback rejection retains exact pending scope",oldScope,pending)
    check_value("Partial migration rollback is never flushed",0,m.registry.flushCalls)
    check_value("Partial rollback does not consolidate staged data",true,before=m.registry.durable)
    m.session = {portalCode:"provider",userId:"technical-two",watchScope:first,watchMigrationScope:pending,watchMigrationBinding:WatchMigrationBinding(pending,first)}
    check_value("Uncertain storage does not authorize watch data",invalid,CurrentWatchScope())
    RetryCachedWatchMigration()
    check_value("Uncertain storage prevents another migration in same runtime",0,m.registry.flushCalls)
    check_value("Uncertain storage preserves pending marker",pending,m.session.watchMigrationScope)
    check_value("Uncertain storage retires shared global watch access",true,m.global.xprWatchStorageUnavailable=true)
    m.watchStorageUnavailable = false
    check_value("Another component cannot read uncertain storage",invalid,CurrentWatchScope())
    ' Simular otro runtime: el guard en memoria no limita recuperación en frío.
    m.watchStorageUnavailable = false
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:false}
    m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
    m.registry.data = {historyScopedV1:FormatJson(history),favoritesScopedV1:FormatJson(favorites),lastLiveScopedV1:FormatJson(live),watchProgress:FormatJson(progress)}
    m.registry.writeCalls = 0
    m.registry.flushCalls = 0
    m.registry.failWriteAttempts = []
    m.registry.failFlushAttempts = [1]
    m.registry.durable = before
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Failed initial flush restores and confirms original values",true,m.registry.flushCalls=2 and m.registry.durable=before)
    check_value("Confirmed rollback keeps proven legacy context readable",oldScope,CurrentWatchScope())
    check_value("Confirmed rollback retains migration marker",oldScope,pending)
    m.registry.writeCalls = 0
    m.registry.flushCalls = 0
    m.registry.failFlushAttempts = [1,2]
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Failed rollback flush retains migration marker",oldScope,pending)
    check_value("Failed rollback flush denies uncertain watch storage",invalid,CurrentWatchScope())
    check_value("Existing global field is retired on uncertain flush",true,m.global.xprWatchStorageUnavailable=true)
    ' No modificar el registro si el guard compartido no puede reservarse.
    ResetMigrationAttempt(history,favorites,live,progress)
    m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,rejectAdd:true}
    before = m.registry.durable
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Rejected global allocation retains migration marker",oldScope,pending)
    check_value("Rejected global allocation prevents registry mutation",true,m.registry.writeCalls=0 and m.registry.flushCalls=0 and m.registry.durable=before)
    check_value("Unmodified storage retains proven legacy access",oldScope,CurrentWatchScope())

    ResetMigrationAttempt(history,favorites,live,progress)
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:false,rejectTrue:true}
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Rejected guard reservation retains migration marker",oldScope,pending)
    check_value("Rejected guard reservation prevents registry mutation",true,m.registry.writeCalls=0 and m.registry.flushCalls=0 and m.registry.durable=before)

    ResetMigrationAttempt(history,favorites,live,progress)
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:false,rejectFalse:true}
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Confirmed migration may settle despite failed guard release",invalid,pending)
    m.session = {portalCode:"provider",watchScope:first}
    check_value("Failed guard release does not publish access",invalid,CurrentWatchScope())
    m.watchStorageUnavailable = false
    check_value("Failed guard release still denies another component",invalid,CurrentWatchScope())

    ResetMigrationAttempt(history,favorites,live,progress)
    m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:false,rejectFalse:true}
    m.registry.failWriteAttempts = [2]
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Confirmed rollback retains exact pending binding",oldScope,pending)
    check_value("Confirmed rollback with stuck guard denies access",invalid,CurrentWatchScope())
    ResetMigrationAttempt(history,favorites,live,progress)
    m.global = invalid
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Missing global guard retains previous binding without writes",true,pending=oldScope and m.registry.writeCalls=0 and m.registry.flushCalls=0)

    ResetMigrationAttempt(history,favorites,live,progress)
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,lieAdd:true}
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Unobserved allocation cannot start migration",true,pending=oldScope and m.registry.writeCalls=0 and m.registry.flushCalls=0)

    ResetMigrationAttempt(history,favorites,live,progress)
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:false,lieTrue:true}
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Unobserved reservation cannot start migration",true,pending=oldScope and m.registry.writeCalls=0 and m.registry.flushCalls=0)

    ResetMigrationAttempt(history,favorites,live,progress)
    m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:"unknown"}
    pending = MigrateLegacyWatchContext("provider",first)
    check_value("Unknown global guard type cannot start migration",true,pending=oldScope and m.registry.writeCalls=0 and m.registry.flushCalls=0)
    check_value("Unknown shared guard type denies watch access",invalid,CurrentWatchScope())
    if CheckMarkerSaveRejection()
        ResetMigrationAttempt(history,favorites,live,progress)
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        m.session = {portalCode:"provider",userId:"technical-two",watchScope:first,watchMigrationScope:oldScope,watchMigrationBinding:WatchMigrationBinding(oldScope,first)}
        m.sessionSaveAttempts = 0
        m.rejectSessionSave = true
        RetryCachedWatchMigration()
        check_value("Failed marker save preserves verified predecessor",oldScope,m.session.watchMigrationScope)
        check_value("Migration with failed marker save keeps moved records",true,ParseJson(m.registry.data.watchProgress)[0].scope=first and ParseJson(m.registry.data.watchProgress)[0].position=42)
        check_value("Unsettled marker cannot expose obsolete watch scope",invalid,CurrentWatchScope())
        m.watchStorageUnavailable = false
        check_value("Unsettled marker denies access across components",invalid,CurrentWatchScope())
        RetryCachedWatchMigration()
        check_value("Unsettled marker waits for fresh runtime",1,m.sessionSaveAttempts)
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        m.watchStorageUnavailable = false
        m.rejectSessionSave = false
        RetryCachedWatchMigration()
        check_value("Fresh runtime settles marker without repeating data writes",true,m.session.watchMigrationScope=invalid and CurrentWatchScope()=first and m.registry.writeCalls=4)
    end if
    if CheckMigrationReadback()
        ResetMigrationAttempt(history,favorites,live,progress)
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
        before = m.registry.durable
        m.registry.lieWriteKey = "historyScopedV1"
        pending = MigrateLegacyWatchContext("provider",first)
        check_value("Unobserved migration write retains predecessor",oldScope,pending)
        check_value("Unobserved migration write restores all original bytes",true,m.registry.durable=before and FormatJson(m.registry.data)=before)
        check_value("Confirmed rollback releases guard",oldScope,CurrentWatchScope())

        ResetMigrationAttempt(history,favorites,live,progress)
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        foreign = FormatJson([{scope:otherScope,contentId:"foreign",position:10}])
        m.registry.flushReplaceKey = "watchProgress"
        m.registry.flushReplaceValue = foreign
        pending = MigrateLegacyWatchContext("provider",first)
        check_value("Post-flush replacement retains predecessor",oldScope,pending)
        check_value("Post-flush replacement is never overwritten",foreign,m.registry.data.watchProgress)
        check_value("Post-flush conflict prevents scope access",invalid,CurrentWatchScope())
        beforeCalls = m.registry.writeCalls
        MigrateLegacyWatchContext("provider",first)
        check_value("Uncertain migration cannot write again",beforeCalls,m.registry.writeCalls)
    end if
    if CheckMigrationSnapshot()
        m.session = {portalCode:"provider",userId:"technical-one",watchScope:oldScope}
        unchanged = [{scope:otherScope,contentId:"foreign",position:10}]
        inserted = FormatJson(progress)
        for each absent in [false,true]
            ResetMigrationAttempt(history,favorites,live,unchanged)
            m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
            if absent then m.registry.data.Delete("watchProgress")
            m.registry.flushReplaceKey = "watchProgress"
            m.registry.flushReplaceValue = inserted
            pending = MigrateLegacyWatchContext("provider",first)
            suffix = " unchanged"
            if absent then suffix = " absent"
            check_value("Flush insertion retains predecessor" + suffix,oldScope,pending)
            check_value("Flush insertion retains foreign mutation" + suffix,true,inserted=m.registry.data.watchProgress)
            check_value("Flush insertion denies access" + suffix,invalid,CurrentWatchScope())
            check_value("Flush insertion restores own values" + suffix,true,FormatJson(history)=m.registry.data.historyScopedV1)
        end for

        ResetMigrationAttempt([],[],[],[])
        m.registry.data.Delete("watchProgress")
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields,xprWatchStorageUnavailable:false,guardReplaceKey:"watchProgress",guardReplaceValue:inserted,registry:m.registry}
        pending = MigrateLegacyWatchContext("provider",first,true)
        check_value("No-op reservation change retains predecessor",oldScope,pending)
        check_value("No-op reservation change remains guarded",true,m.global.xprWatchStorageUnavailable=true and CurrentWatchScope()=invalid)
        check_value("No-op reservation change does not write or flush",true,m.registry.writeCalls=0 and m.registry.flushCalls=0 and m.registry.data.watchProgress=inserted)

        ResetMigrationAttempt(history,favorites,live,unchanged)
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        m.registry.writeReplaceKey = "watchProgress"
        m.registry.writeReplaceValue = inserted
        pending = MigrateLegacyWatchContext("provider",first)
        check_value("Between-write mutation retains predecessor",oldScope,pending)
        check_value("Between-write mutation restores only own values",true,m.registry.data.historyScopedV1=FormatJson(history) and m.registry.data.watchProgress=inserted)
        check_value("Between-write mutation cannot touch later collections",true,m.registry.writeCalls=2 and m.registry.flushCalls=0)
        check_value("Between-write mutation remains guarded",invalid,CurrentWatchScope())

        ResetMigrationAttempt(history,favorites,live,unchanged)
        m.registry.data.Delete("watchProgress")
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        pending = MigrateLegacyWatchContext("provider",first)
        check_value("Stable absent collection permits migration",true,pending=invalid and m.registry.writeCalls=3 and not m.registry.data.DoesExist("watchProgress"))
        ResetMigrationAttempt([],[],[],[])
        m.registry.data.Delete("watchProgress")
        m.global = {HasField:MigrationGlobalHasField,SetField:MigrationGlobalSetField,AddFields:MigrationGlobalAddFields}
        pending = MigrateLegacyWatchContext("provider",first)
        check_value("Stable no-op settles without writes",true,pending=invalid and m.registry.writeCalls=0 and m.registry.flushCalls=0 and CurrentWatchScope()=oldScope)
    end if
    print "FAILURES="; m.failures
end sub
