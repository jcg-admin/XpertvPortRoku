function FixturePortalSessionRegistry() as Dynamic
    return m.registry
end function
function FixtureSessionExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function FixtureSessionRead(key as String) as String
    value = m.data[key]
    if m.revokeOnRead = true
        m.sharedGuard.xprPortalSessionStorageUnavailable = true
    end if
    return value
end function
function FixtureSessionWrite(key as String,value as String) as Boolean
    m.writes++
    ' Una escritura puede modificar el valor antes de notificar rechazo.
    if m.rejectWrites.Count()>0 and m.rejectWrites[0]=m.writes
        m.rejectWrites.Shift()
        if m.mutateOnReject then m.data[key]=value
        return false
    end if
    m.data[key]=value
    return true
end function
function FixtureSessionDelete(key as String) as Boolean
    if m.deletes=invalid then m.deletes=0
    m.deletes++
    if m.rejectDeletes<>invalid
        for each attempt in m.rejectDeletes
            if attempt=m.deletes
                if m.mutateOnReject then m.data.Delete(key)
                return false
            end if
        end for
    end if
    return m.data.Delete(key)
end function
function FixtureSessionFlush() as Boolean
    m.flushes++
    if m.rejectFlushes.Count()>0 and m.rejectFlushes[0]=m.flushes
        m.rejectFlushes.Shift()
        return false
    end if
    m.durable=m.data.session
    m.durableCooldown=m.data.lastReauth
    return true
end function
function FixtureSessionHasField(field as String) as Boolean
    return m.DoesExist(field)
end function
function FixtureSessionSetField(field as String,value as Dynamic) as Boolean
    if m.rejectTrue=true and value=true then return false
    if m.lieTrue=true and value=true then return true
    m[field]=value
    return true
end function
function FixtureSessionAddFields(fields as Object) as Boolean
    if m.rejectAdd=true then return false
    for each field in fields
        m[field]=fields[field]
    end for
    return true
end function
sub ResetSessionStorage()
    m.portalSessionStorageUnavailable=false
    original=FormatJson({userId:"synthetic-old",kv:"test"})
    m.registry={data:{session:original},durable:original,writes:0,flushes:0,rejectWrites:[],rejectFlushes:[],mutateOnReject:false,Exists:FixtureSessionExists,Read:FixtureSessionRead,Write:FixtureSessionWrite,Delete:FixtureSessionDelete,Flush:FixtureSessionFlush}
    m.global={HasField:FixtureSessionHasField,SetField:FixtureSessionSetField,AddFields:FixtureSessionAddFields}
end sub
function SaveSyntheticSession() as Dynamic
    nextSession={userId:"synthetic-new",kv:"test"}
    if FixtureCheckedSessionWrite() then return v4a23(nextSession)
    v4a23(nextSession)
    return invalid
end function
sub Main()
    m.failures=0
    ResetSessionStorage()
    saved=SaveSyntheticSession()
    check_value("Successful session write has matching durable value",true,m.registry.durable=m.registry.data.session and v4a25().userId="synthetic-new")
    if FixtureCheckedSessionWrite() then check_value("Successful session write confirms result",true,saved)

    ResetSessionStorage()
    before=m.registry.durable
    m.registry.rejectWrites=[1]
    m.registry.mutateOnReject=true
    saved=SaveSyntheticSession()
    check_value("Rejected write retains original durable record",true,m.registry.durable=before and m.registry.data.session=before)
    if FixtureCheckedSessionWrite() then check_value("Rejected write cannot confirm session",false,saved)

    ResetSessionStorage()
    before=m.registry.durable
    m.registry.rejectFlushes=[1]
    saved=SaveSyntheticSession()
    check_value("Rejected initial flush restores exact prior readback",true,m.registry.data.session=before and m.registry.durable=before)
    check_value("Confirmed restoration leaves previous technical session readable","synthetic-old",v4a25().userId)

    ResetSessionStorage()
    before=m.registry.durable
    m.registry.rejectWrites=[1,2]
    m.registry.mutateOnReject=true
    saved=SaveSyntheticSession()
    check_value("Rejected rollback must not flush uncertain storage",0,m.registry.flushes)
    check_value("Uncertain rollback cannot supply a technical session",invalid,v4a25().userId)
    m.portalSessionStorageUnavailable=false
    check_value("Uncertain rollback retires shared technical access",invalid,v4a25().userId)

    ResetSessionStorage()
    m.global.rejectAdd=true
    saved=SaveSyntheticSession()
    check_value("Rejected shared reservation prevents registry mutation",true,m.registry.writes=0 and m.registry.flushes=0)
    check_value("Rejected reservation preserves readable previous session","synthetic-old",v4a25().userId)

    ResetSessionStorage()
    m.global.xprPortalSessionStorageUnavailable=false
    m.global.lieTrue=true
    saved=SaveSyntheticSession()
    check_value("Unobserved reservation prevents registry mutation",true,m.registry.writes=0 and m.registry.flushes=0)

    ResetSessionStorage()
    m.global=invalid
    saved=SaveSyntheticSession()
    check_value("Missing global prevents registry mutation",true,m.registry.writes=0 and m.registry.flushes=0)

    ResetSessionStorage()
    m.global.xprPortalSessionStorageUnavailable="unknown"
    check_value("Wrong global type cannot admit technical access",invalid,v4a25().userId)

    ResetSessionStorage()
    check_value("Fresh guard has no implicit authorization changes","synthetic-old",v4a25().userId)
    check_value("Fixture starts with no attempted write",0,m.registry.writes)
    check_value("Fixture starts with no flush",0,m.registry.flushes)
    if FixtureCheckedSessionWrite()
        m.registry=invalid
        check_value("Unavailable registry returns unsuccessful write",false,SaveSyntheticSession())
    end if
    if CheckReadRevocation()
        ResetSessionStorage()
        m.registry.sharedGuard = m.global
        m.registry.revokeOnRead = true
        check_value("Read revoked during registry access cannot expose old technical identity",invalid,v4a25().userId)
        check_value("Revoked read leaves shared exclusion intact",true,m.global.xprPortalSessionStorageUnavailable=true and m.registry.writes=0 and m.registry.flushes=0)
        ResetSessionStorage()
        m.registry.sharedGuard = m.global
        m.registry.revokeOnRead = false
        check_value("Stable read still returns the existing technical identity","synthetic-old",v4a25().userId)
    end if
    if CheckTechnicalResetCases() then CheckTechnicalReset()
    print "FAILURES=";m.failures
end sub

sub ResetTechnicalRecord()
    ResetSessionStorage()
    m.registry.data.lastReauth="123"
    m.registry.data.unrelated="preserve"
    m.registry.durableCooldown="123"
    m.registry.deletes=0
end sub
function ExecuteTechnicalReset() as Dynamic
    if FixtureCheckedTechnicalReset() then return v4a24()
    v4a24()
    return invalid
end function
sub CheckTechnicalReset()
    ResetTechnicalRecord()
    saved=ExecuteTechnicalReset()
    check_value("Confirmed reset removes only session and cooldown",true,not m.registry.data.DoesExist("session") and not m.registry.data.DoesExist("lastReauth") and m.registry.data.unrelated="preserve")
    if FixtureCheckedTechnicalReset() then check_value("Confirmed reset reports success",true,saved)

    ResetTechnicalRecord()
    prior=m.registry.data.session
    m.registry.rejectDeletes=[2]
    m.registry.mutateOnReject=true
    saved=ExecuteTechnicalReset()
    check_value("Rejected second delete restores both technical records",true,m.registry.data.session=prior and m.registry.data.lastReauth="123")
    check_value("Rejected delete preserves prior durable bytes",true,m.registry.durable=prior and m.registry.durableCooldown="123")
    if FixtureCheckedTechnicalReset() then check_value("Rejected reset reports not confirmed",false,saved)

    ResetTechnicalRecord()
    prior=m.registry.data.session
    m.registry.rejectFlushes=[1]
    saved=ExecuteTechnicalReset()
    check_value("Rejected flush restores exact original readback",true,m.registry.data.session=prior and m.registry.data.lastReauth="123" and m.registry.durable=prior and m.registry.durableCooldown="123")

    ResetTechnicalRecord()
    m.registry.rejectDeletes=[2]
    m.registry.mutateOnReject=true
    m.registry.rejectWrites=[1]
    saved=ExecuteTechnicalReset()
    check_value("Uncertain reset rollback never intentionally flushes",0,m.registry.flushes)
    check_value("Uncertain reset rollback retires shared technical access",true,m.global.xprPortalSessionStorageUnavailable=true and v4a25().userId=invalid)

    ResetTechnicalRecord()
    prior=m.registry.data.session
    m.global.rejectAdd=true
    saved=ExecuteTechnicalReset()
    check_value("Rejected technical reset reservation cannot mutate records",true,m.registry.deletes=0 and m.registry.flushes=0 and m.registry.data.session=prior and m.registry.data.lastReauth="123")

    ResetTechnicalRecord()
    m.registry.data.Delete("session")
    m.registry.data.Delete("lastReauth")
    saved=ExecuteTechnicalReset()
    check_value("Already absent technical record reset is idempotent",true,m.registry.deletes=0 and m.registry.flushes=0)

    if FixtureCheckedTechnicalReset()
        ResetTechnicalRecord()
        m.registry=invalid
        check_value("Unavailable reset registry returns unsuccessful",false,ExecuteTechnicalReset())
    end if
end sub
