function WatchContextId(value as Dynamic) as Boolean
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    if Len(value) = 0 or Len(value) > 128 then return false
    allowed = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"
    for i = 1 to Len(value)
        if Instr(1, allowed, Mid(value,i,1)) = 0 then return false
    end for
    return true
end function

function WatchScopePair(provider as Dynamic, account as Dynamic) as Dynamic
    if not WatchContextId(provider) or not WatchContextId(account) then return invalid
    return "watch-v1:" + Len(provider).ToStr() + ":" + provider + Len(account).ToStr() + ":" + account
end function

function IsWatchScope(value as Dynamic) as Boolean
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    if Len(value) <> 67 or Left(value,3) <> "v1:" then return false
    for i = 4 to Len(value)
        if Instr(1,"0123456789abcdef",Mid(value,i,1)) = 0 then return false
    end for
    return true
end function

function WatchScopeDigest(pair as String) as Dynamic
    digest = CreateObject("roEVPDigest")
    bytes = CreateObject("roByteArray")
    if digest = invalid or bytes = invalid then return invalid
    if digest.Setup("sha256") <> 0 then return invalid
    bytes.FromAsciiString(pair)
    encoded = digest.Process(bytes)
    if Type(encoded) <> "String" and Type(encoded) <> "roString" then return invalid
    scope = "v1:" + LCase(encoded)
    if not IsWatchScope(scope) then return invalid
    return scope
end function

function BuildVerifiedWatchScope(data as Object, selectedProvider as String) as Dynamic
    if Type(data) <> "roAssociativeArray" then return invalid
    pair = ProviderLocalWatchPair(selectedProvider)
    if pair = invalid then return invalid
    explicitProvider = false
    if data.portalCode <> invalid
        if not WatchContextId(data.portalCode) or data.portalCode <> selectedProvider then return invalid
        explicitProvider = true
    end if
    entries = data.portalCodeList
    if entries <> invalid
        if Type(entries) <> "roArray" then return invalid
        for each entry in entries
            if Type(entry) <> "roAssociativeArray" then return invalid
            if not WatchContextId(entry.portalCode) or entry.portalCode <> selectedProvider then return invalid
            explicitProvider = true
        end for
    end if
    ' El valor predeterminado del contrato de activación existente no es una cuenta.
    if not explicitProvider and selectedProvider <> "masnew" then return invalid
    return WatchScopeDigest(pair)
end function

function IsWatchStorageFlag(value as Dynamic) as Boolean
    kind = LCase(Type(value))
    return kind = "boolean" or kind = "roboolean"
end function

function WatchStorageUnavailable() as Boolean
    if m.watchStorageUnavailable = true then return true
    if m.global = invalid then return false
    if not m.global.HasField("xprWatchStorageUnavailable") then return false
    value = m.global.xprWatchStorageUnavailable
    if not IsWatchStorageFlag(value) then return true
    return value = true
end function

function ReserveWatchStorageGuard() as Boolean
    if m.global = invalid or WatchStorageUnavailable() then return false
    if m.global.HasField("xprWatchStorageUnavailable")
        accepted = m.global.SetField("xprWatchStorageUnavailable", true)
    else
        accepted = m.global.AddFields({xprWatchStorageUnavailable:true})
    end if
    if not accepted then return false
    if not m.global.HasField("xprWatchStorageUnavailable") then return false
    value = m.global.xprWatchStorageUnavailable
    if not IsWatchStorageFlag(value) then return false
    if value <> true then return false
    m.watchStorageUnavailable = true
    return true
end function

sub ReleaseWatchStorageGuard()
    if m.global = invalid then return
    if not m.global.HasField("xprWatchStorageUnavailable") then return
    value = m.global.xprWatchStorageUnavailable
    if not IsWatchStorageFlag(value) then return
    if value <> true then return
    if not m.global.SetField("xprWatchStorageUnavailable", false) then return
    if not m.global.HasField("xprWatchStorageUnavailable") then return
    value = m.global.xprWatchStorageUnavailable
    if not IsWatchStorageFlag(value) then return
    if value = false then m.watchStorageUnavailable = false
end sub

function CurrentWatchScope() as Dynamic
    ' El marcador sólo se emite tras la activación que posee la respuesta.
    ' No sustituye la autorización del Portal ni convierte un token en identidad.
    ' Una restauración no confirmada retira el acceso al estado compartido
    ' durante este runtime; no altera la sesión técnica del proveedor.
    if WatchStorageUnavailable() then return invalid
    if not v4a26() then return invalid
    session = v4a25()
    if Type(session) <> "roAssociativeArray" or not IsWatchScope(session.watchScope) then return invalid
    pair = ProviderLocalWatchPair(session.portalCode)
    if pair = invalid then return invalid
    computed = WatchScopeDigest(pair)
    if computed <> invalid and computed = session.watchScope
        if session.watchMigrationScope <> invalid then return VerifiedPendingWatchScope(session, computed)
        return computed
    end if
    ' La vinculación histórica exacta conserva acceso hasta una migración verificada.
    return LegacyVerifiedWatchScope(session)
end function


function ProviderLocalWatchPair(provider as Dynamic) as Dynamic
    if not WatchContextId(provider) then return invalid
    ' Un contexto local único; los consumidores sólo reciben la huella opaca.
    return "watch-local-v1:" + Len(provider).ToStr() + ":" + provider
end function

function LegacyVerifiedWatchScope(session as Dynamic) as Dynamic
    if Type(session) <> "roAssociativeArray" or not IsWatchScope(session.watchScope) then return invalid
    pair = WatchScopePair(session.portalCode,session.userId)
    if pair = invalid then return invalid
    computed = WatchScopeDigest(pair)
    if computed = invalid or computed <> session.watchScope then return invalid
    return computed
end function

function WatchMigrationBinding(previous as Dynamic, successor as Dynamic) as Dynamic
    if not IsWatchScope(previous) or not IsWatchScope(successor) or previous = successor then return invalid
    ' Vincula el marcador al contexto local sucesor, sin conservar un identificador
    ' técnico anterior. Es una comprobación de consistencia, no autenticación.
    return WatchScopeDigest("watch-migration-v1:" + successor + ":" + previous)
end function

function VerifiedPendingWatchScope(session as Object, successor as Dynamic) as Dynamic
    previous = session.watchMigrationScope
    binding = WatchMigrationBinding(previous, successor)
    if binding = invalid then return invalid
    if session.watchMigrationBinding = binding then return previous
    ' Compatibilidad conservadora: un marcador antiguo sin prueba sólo se puede
    ' recuperar si la identidad histórica aún coincide con el proveedor actual.
    if session.watchMigrationBinding = invalid
        pair = WatchScopePair(session.portalCode, session.userId)
        if pair <> invalid and WatchScopeDigest(pair) = previous then return previous
    end if
    return invalid
end function

function PlanLocalWatchMigration(raw as String, field as String, previous as String, successor as String, provider as String, key as String, limit as Integer) as Dynamic
    if Len(raw) > limit then return invalid
    rows = ParseJSON(raw)
    if Type(rows) <> "roArray" then return invalid
    matches = 0
    hasDestination = false
    for each row in rows
        if Type(row) <> "roAssociativeArray" then return invalid
        if key = "historyScopedV1"
            ' Los marcadores del historial y de Continuar viendo deben coincidir.
            continuation = row._homeContinueScope
            if continuation <> invalid and continuation <> row[field]
                if row[field] = previous or row[field] = successor or continuation = previous or continuation = successor then return invalid
            end if
        end if
        if row[field] = successor then hasDestination = true
        if row[field] = previous
            if key = "lastLiveScopedV1" and row.provider <> provider then return invalid
            matches++
        end if
    end for
    if matches = 0 then return {changed:false}
    if hasDestination then return invalid
    if (key = "favoritesScopedV1" or key = "lastLiveScopedV1") and matches <> 1 then return invalid
    for each row in rows
        if row[field] = previous
            row[field] = successor
            if key = "historyScopedV1" and row._homeContinueScope = previous then row._homeContinueScope = successor
        end if
    end for
    encoded = FormatJson(rows)
    if Len(encoded) > limit then return invalid
    return {changed:true,encoded:encoded}
end function

function PendingLegacyWatchMigrationScope(provider as String, nextScope as Dynamic) as Dynamic
    if not IsWatchScope(nextScope) or not v4a26() then return invalid
    pair = ProviderLocalWatchPair(provider)
    if pair = invalid or WatchScopeDigest(pair) <> nextScope then return invalid
    session = v4a25()
    if session.portalCode <> provider then return invalid
    previous = LegacyVerifiedWatchScope(session)
    ' El marcador puede prepararse sin alterar ninguna colección.
    if previous = invalid and session.watchScope = nextScope
        previous = VerifiedPendingWatchScope(session, nextScope)
    end if
    if previous = invalid or previous = nextScope then return invalid
    return previous
end function

function WatchMigrationMatches(reg as Object, key as String, expected as String) as Boolean
    if not reg.Exists(key) then return false
    return reg.Read(key) = expected
end function

function WatchMigrationSnapshotMatches(reg as Object, snapshots as Object) as Boolean
    for each snapshot in snapshots
        if reg.Exists(snapshot.key) <> snapshot.exists then return false
        if snapshot.exists
            expected = snapshot.raw
            if snapshot.written then expected = snapshot.encoded
            if not WatchMigrationMatches(reg, snapshot.key, expected) then return false
        end if
    end for
    return true
end function

function RestoreWatchMigration(reg as Object, attempted as Object, snapshots as Object) as Boolean
    restored = true
    for each plan in attempted
        if not WatchMigrationMatches(reg, plan.key, plan.raw)
            ' No sobrescribir datos que otro propietario modificó.
            if not WatchMigrationMatches(reg, plan.key, plan.encoded)
                restored = false
            else
                if not reg.Write(plan.key, plan.raw) then restored = false
                if not WatchMigrationMatches(reg, plan.key, plan.raw) then restored = false
            end if
        end if
        plan.written = false
    end for
    if not restored then return false
    ' No consolidar una representación ajena o parcial, incluso si pertenece
    ' a una colección que no necesitaba migrarse originalmente.
    if not WatchMigrationSnapshotMatches(reg, snapshots) then return false
    if attempted.Count() = 0 then return true
    if not reg.Flush() then return false
    return WatchMigrationSnapshotMatches(reg, snapshots)
end function

function MigrateLegacyWatchContext(provider as String, nextScope as Dynamic, holdGuard=false as Boolean) as Dynamic
    previous = PendingLegacyWatchMigrationScope(provider, nextScope)
    if previous = invalid then return invalid
    if WatchStorageUnavailable() then return previous
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg = invalid then return previous
    collections = [{key:"historyScopedV1",field:"_historyScope",limit:32768},{key:"favoritesScopedV1",field:"scope",limit:32768},{key:"lastLiveScopedV1",field:"scope",limit:32768},{key:"watchProgress",field:"scope",limit:8192}]
    snapshots = []
    plans = []
    for each collection in collections
        snapshot = {key:collection.key,exists:reg.Exists(collection.key),written:false}
        if snapshot.exists
            snapshot.raw = reg.Read(collection.key)
            plan = PlanLocalWatchMigration(snapshot.raw, collection.field, previous, nextScope, provider, collection.key, collection.limit)
            if plan = invalid then return previous
            if plan.changed
                snapshot.encoded = plan.encoded
                plans.Push(snapshot)
            end if
        end if
        snapshots.Push(snapshot)
    end for
    ' Reservar incluso sin cambios: retirar el marcador exige que todas las
    ' colecciones conserven su representación y existencia observadas.
    if not ReserveWatchStorageGuard() then return previous
    if not WatchMigrationSnapshotMatches(reg, snapshots) then return previous
    if plans.Count() = 0
        if not holdGuard then ReleaseWatchStorageGuard()
        return invalid
    end if
    attempted = []
    saved = true
    conflict = false
    for each plan in plans
        ' Confirmar todas las colecciones, no sólo la siguiente escritura.
        if not WatchMigrationSnapshotMatches(reg, snapshots)
            conflict = true
            saved = false
            exit for
        end if
        attempted.Push(plan)
        saved = reg.Write(plan.key, plan.encoded)
        if saved then saved = WatchMigrationMatches(reg, plan.key, plan.encoded)
        if not saved then exit for
        plan.written = true
    end for
    if saved and not WatchMigrationSnapshotMatches(reg, snapshots)
        saved = false
        conflict = true
    end if
    if saved then saved = reg.Flush()
    if saved and not WatchMigrationSnapshotMatches(reg, snapshots)
        saved = false
        conflict = true
    end if
    if saved
        if not holdGuard then ReleaseWatchStorageGuard()
        return invalid
    end if
    ' Sólo restaurar valores propios verificados. Un conflicto conserva la
    ' exclusión compartida hasta una nueva inicialización.
    restored = RestoreWatchMigration(reg, attempted, snapshots)
    if restored and not conflict then ReleaseWatchStorageGuard()
    return previous
end function

sub RetryCachedWatchMigration()
    if WatchStorageUnavailable() then return
    if not v4a26() then return
    session = v4a25()
    if Type(session) <> "roAssociativeArray" or not IsWatchScope(session.watchMigrationScope) then return
    pair = ProviderLocalWatchPair(session.portalCode)
    if pair = invalid then return
    nextScope = WatchScopeDigest(pair)
    if nextScope = invalid or session.watchScope <> nextScope then return
    if VerifiedPendingWatchScope(session, nextScope) = invalid then return
    if MigrateLegacyWatchContext(session.portalCode,nextScope,true) = invalid
        session.Delete("watchMigrationScope")
        session.Delete("watchMigrationBinding")
        ' La exclusión local sigue activa si no se confirma el marcador.
        if v4a23(session) then ReleaseWatchStorageGuard()
    end if
end sub
