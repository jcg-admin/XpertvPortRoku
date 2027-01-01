function FixtureScene() as Dynamic
    return m.scene
end function

function FixtureHasField(name as String) as Boolean
    return m.DoesExist(name)
end function

function FixtureSameScene(node as Object) as Boolean
    return m.nodeId = node.nodeId
end function

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    if Type(value) = "roAssociativeArray" then return ""
    return value.ToStr()
end function

function FixtureClockSeconds() as Integer
    return 4000
end function
function FixtureClock() as Object
    return {AsSeconds:FixtureClockSeconds}
end function

function q9(values as Object, offset as Integer) as String
    return "renewal_fixture"
end function

function FixtureExists(key as String) as Boolean
    if m.lieExistsOnce=true and m.writes=1
        m.lieExistsOnce=false
        return false
    end if
    return m.timestamp <> invalid
end function

function FixtureRead(key as String) as String
    if m.lieRead=true then return "1"
    if m.lieReadOnce=true and m.writes=1
        m.lieReadOnce=false
        return "1"
    end if
    if m.lieRollbackRead=true and m.writes=2 then return "1"
    return m.timestamp
end function

function FixtureWrite(key as String, value as String) as Boolean
    m.writes = m.writes + 1
    if m.rejectWrite=true then return false
    m.timestamp = value
    return true
end function

function FixtureDelete(key as String) as Boolean
    m.deletes++
    if m.rejectDelete=true then return false
    m.timestamp=invalid
    return true
end function

function FixtureFlush() as Boolean
    if m.flushes=invalid then m.flushes=0
    m.flushes++
    m.flushedTimestamp=m.timestamp
    if m.rejectFirstFlush=true and m.flushes=1 then return false
    return m.rejectFlush<>true
end function

function FixtureRegistry() as Object
    return m.registry
end function

function v4a36(code as String) as Boolean
    return code = "fixture_expired"
end function

function v4a21() as Dynamic
    return invalid
end function

function v4a05(data as String, key as Dynamic) as String
    return ""
end function

sub Main()
    m.failures = 0
    m.registry = {Exists:FixtureExists, Read:FixtureRead, Write:FixtureWrite, Flush:FixtureFlush, writes:0}
    m.top = {getScene:FixtureScene, scene:invalid}
    refused = "{""returnCode"":""fixture_unclassified""}"
    status = {renewing:false}
    result = Api_ParseOp(refused, status)
    check_value("Detached response yields no data or pending renewal", true, result = invalid and status.renewing = false)
    check_value("Detached response does not consume retry cooldown", 0, m.registry.writes)

    scene = {sessionStale:false, HasField:FixtureHasField}
    m.top.scene = scene
    Api_ParseOp(refused, status)
    check_value("First attached refusal can still request recovery", true, scene.sessionStale and status.renewing)
    check_value("Generic recovery persists cooldown exactly once", 1, m.registry.writes)

    scene.sessionStale = false
    status.renewing = false
    Api_ParseOp(refused, status)
    check_value("A second attached generic refusal respects cooldown", true, scene.sessionStale = false and status.renewing = false and m.registry.writes = 1)
    Api_ParseOp("{""returnCode"":""fixture_expired""}", status)
    check_value("Explicit expiry still signals during generic cooldown", true, scene.sessionStale and status.renewing and m.registry.writes = 1)
    result = Api_ParseOp("{""returnCode"":0,""data"":{""items"":[1]}}", {})
    successItems = invalid
    if result <> invalid then successItems = result.items
    check_value("Successful response still returns data", "[1]", FormatJson(successItems))
    if m.checkBoxedCode then CheckBoxedReturnCodes(scene)
    if m.checkShape
        samples = ["{""data"":{}}", "{""returnCode"":true}", "{""returnCode"":{}}"]
        if m.checkBlankCodes
            samples.Push("{""returnCode"":""""}")
            samples.Push("{""returnCode"":""   ""}")
        end if
        for each raw in samples
            m.registry.timestamp = invalid
            m.registry.writes = 0
            scene.sessionStale = false
            status.renewing = false
            result = Api_ParseOp(raw, status)
            check_value("Malformed application envelope does not trigger renewal or persist cooldown", true, result = invalid and not scene.sessionStale and not status.renewing and m.registry.writes = 0)
        end for
    end if
    if m.checkBoundary
        m.registry.timestamp = invalid
        m.registry.writes = 0
        status.renewing = true
        scene.sessionStale = true
        samples = ["null", "[]", "{}", "{""returnCode"":0.5}", "{""returnCode"":false}"]
        for each raw in samples
            result = Api_ParseOp(raw, status)
            check_value("Unclassified response preserves pending state", true, result = invalid and scene.sessionStale and status.renewing and m.registry.writes = 0)
        end for
        samples = ["{""returnCode"":""0"",""data"":false}", "{""returnCode"":0,""data"":[]}", "{""returnCode"":0,""data"":""""}"]
        expected = ["false", "[]", Chr(34) + Chr(34)]
        for index = 0 to samples.Count() - 1
            result = Api_ParseOp(samples[index], status)
            check_value("Successful payload bytes remain unchanged", expected[index], FormatJson(result))
        end for
        check_value("Successful payloads leave pending flags untouched", true, scene.sessionStale and status.renewing and m.registry.writes = 0)
        scene.sessionStale = false
        status.renewing = false
        result = Api_ParseOp("{""returnCode"":"" 0 "",""data"":true}", status)
        check_value("Padded zero remains failure, not success", true, result = invalid and scene.sessionStale and status.renewing and m.registry.writes = 1)
        scene.sessionStale = false
        result = Api_ParseOp("{""returnCode"":""fixture_expired""}")
        check_value("Expiry does not require a status output", true, result = invalid and scene.sessionStale and m.registry.writes = 1)
        m.top.scene = invalid
        result = Api_ParseOp("{""returnCode"":""fixture_expired""}", status)
        check_value("Detached expiry preserves an existing pending status", true, result = invalid and status.renewing and m.registry.writes = 1)
    end if
    if m.checkSignalOwner then CheckSignalOwner(refused)
    if m.checkCooldownStorage then CheckCooldownStorage(refused)
    if m.checkCooldownRollback then CheckCooldownRollback(refused)
    if m.checkCooldownInitialRollback then CheckCooldownInitialRollback(refused)
    print "FAILURES=";m.failures
end sub

sub CheckSignalOwner(refused as String)
    child = {nodeId:"library", sessionStale:false, HasField:FixtureHasField}
    host = {nodeId:"host", sessionStale:false, librarySignalOwner:child, HasField:FixtureHasField, IsSameNode:FixtureSameScene}
    m.top.scene = host
    m.registry.timestamp = invalid
    m.registry.writes = 0
    status = {renewing:false}
    result = Api_ParseOp(refused, status)
    check_value("Embedded signal reaches library owner only", true, result = invalid and child.sessionStale and not host.sessionStale and status.renewing and m.registry.writes = 1)
    missingField = {nodeId:"not-owner", HasField:FixtureHasField}
    for each owner in [invalid, host, missingField]
        host.librarySignalOwner = owner
        host.sessionStale = false
        status.renewing = false
        m.registry.timestamp = invalid
        m.registry.writes = 0
        result = Api_ParseOp(refused, status)
        check_value("Declared host without a valid child does not consume cooldown", true, result = invalid and not host.sessionStale and not status.renewing and m.registry.writes = 0)
    end for
    m.top.scene = missingField
    result = Api_ParseOp(refused, status)
    check_value("Flat scene without a declared signal does not consume cooldown", true, result = invalid and not status.renewing and m.registry.writes = 0)
end sub


sub ResetCooldownStorage()
    m.registry = {Exists:FixtureExists, Read:FixtureRead, Write:FixtureWrite, Delete:FixtureDelete, Flush:FixtureFlush, writes:0,flushes:0,deletes:0}
    m.portalSessionStorageUnavailable=false
    m.global={HasField:FixtureHasField}
    m.top.scene={sessionStale:false,HasField:FixtureHasField}
end sub
sub CheckCooldownStorage(refused as String)
    ResetCooldownStorage()
    status={renewing:false}
    m.registry.rejectWrite=true
    result=Api_ParseOp(refused,status)
    check_value("Rejected generic cooldown write cannot signal renewal",true,result=invalid and not m.top.scene.sessionStale and not status.renewing and m.registry.writes=1)
    check_value("Rejected cooldown write is not flushed",0,m.registry.flushes)
    Api_ParseOp("{""returnCode"":""fixture_expired""}",status)
    check_value("Explicit expiry remains admissible despite cooldown failure",true,m.top.scene.sessionStale and status.renewing and m.registry.writes=1)

    ResetCooldownStorage()
    status.renewing=false
    m.registry.rejectFlush=true
    result=Api_ParseOp(refused,status)
    flushes=1
    if m.checkCooldownRestore then flushes=2
    check_value("Rejected cooldown flush cannot signal generic renewal",true,result=invalid and not m.top.scene.sessionStale and not status.renewing and m.registry.writes=1 and m.registry.flushes=flushes)

    ResetCooldownStorage()
    status.renewing=false
    m.registry.lieRead=true
    result=Api_ParseOp(refused,status)
    check_value("Unconfirmed cooldown readback cannot signal renewal",true,result=invalid and not m.top.scene.sessionStale and not status.renewing and m.registry.writes=1)
    if m.checkCooldownRestore
        check_value("Unobserved cooldown value is not intentionally flushed",true,m.registry.flushes=1 and m.registry.flushedTimestamp=invalid)
    else
        check_value("Unobserved cooldown value is not intentionally flushed",0,m.registry.flushes)
    end if

    ResetCooldownStorage()
    status.renewing=false
    m.registry.timestamp="malformed"
    result=Api_ParseOp(refused,status)
    check_value("Corrupt cooldown record cannot authorize fallback renewal",true,result=invalid and not m.top.scene.sessionStale and not status.renewing and m.registry.writes=0)

    ResetCooldownStorage()
    status.renewing=false
    m.global.xprPortalSessionStorageUnavailable=true
    result=Api_ParseOp(refused,status)
    check_value("Uncertain technical storage prevents unrelated cooldown flush",true,result=invalid and not m.top.scene.sessionStale and not status.renewing and m.registry.writes=0 and m.registry.flushes=0)
    Api_ParseOp("{""returnCode"":""fixture_expired""}",status)
    check_value("Known explicit expiry still reaches the declared owner",true,m.top.scene.sessionStale and status.renewing and m.registry.writes=0)

    if m.checkRegistryUnavailable
        ResetCooldownStorage()
        status.renewing=false
        m.registry=invalid
        result=Api_ParseOp(refused,status)
        check_value("Unavailable cooldown registry safely rejects fallback",true,result=invalid and not m.top.scene.sessionStale and not status.renewing)
        Api_ParseOp("{""returnCode"":""fixture_expired""}",status)
        check_value("Explicit expiry needs no cooldown registry",true,m.top.scene.sessionStale and status.renewing)
    end if
end sub

sub CheckCooldownRollback(refused as String)
    for each hadPrevious in [false,true]
        ResetCooldownStorage()
        if hadPrevious then m.registry.timestamp="1000"
        status={renewing:false}
        m.registry.rejectFirstFlush=true
        result=Api_ParseOp(refused,status)
        check_value("Rejected flush cannot publish recovery",true,result=invalid and not status.renewing and not m.top.scene.sessionStale)
        restored=false
        if hadPrevious
            restored=m.registry.timestamp="1000"
        else
            restored=not m.registry.Exists("cooldown")
        end if
        check_value("Failed cooldown flush restores previous record",true,restored and m.registry.flushes=2)
        Api_ParseOp(refused,status)
        check_value("Recovered registry can immediately admit another refusal",true,status.renewing and m.top.scene.sessionStale and m.registry.timestamp="4000")
        status.renewing=false : m.top.scene.sessionStale=false
        Api_ParseOp(refused,status)
        check_value("Confirmed cooldown still suppresses repeated refusal",true,not status.renewing and not m.top.scene.sessionStale)
    end for
    ResetCooldownStorage()
    status={renewing:false}
    m.registry.rejectFirstFlush=true
    m.registry.rejectDelete=true
    Api_ParseOp(refused,status)
    check_value("Unrecoverable rollback cannot authorize generic renewal",true,not status.renewing and not m.top.scene.sessionStale)
    Api_ParseOp(refused,status)
    check_value("Unconfirmed new record never claims successful renewal",true,not status.renewing and not m.top.scene.sessionStale)
    Api_ParseOp("{""returnCode"":""fixture_expired""}",status)
    check_value("Explicit expiry remains separate from uncertain cooldown",true,status.renewing and m.top.scene.sessionStale)
end sub

sub CheckCooldownInitialRollback(refused as String)
    for each hadPrevious in [false,true]
        for each fault in ["exists","read"]
            ResetCooldownStorage()
            if hadPrevious then m.registry.timestamp="1000"
            if fault="exists" then m.registry.lieExistsOnce=true
            if fault="read" then m.registry.lieReadOnce=true
            status={renewing:false}
            Api_ParseOp(refused,status)
            check_value("Unconfirmed initial "+fault+" cannot signal renewal",true,not status.renewing and not m.top.scene.sessionStale)
            restored=false
            if hadPrevious
                restored=m.registry.timestamp="1000" and m.registry.flushedTimestamp="1000"
            else
                restored=not m.registry.Exists("cooldown") and m.registry.flushedTimestamp=invalid
            end if
            check_value("Unconfirmed initial "+fault+" restores and flushes only prior state",true,restored and m.registry.flushes=1)
            Api_ParseOp(refused,status)
            check_value("Recovered initial "+fault+" admits a legitimate refusal",true,status.renewing and m.top.scene.sessionStale and m.registry.timestamp="4000")
        end for
    end for
    ResetCooldownStorage()
    m.registry.timestamp="1000"
    m.registry.lieReadOnce=true
    m.registry.lieRollbackRead=true
    status={renewing:false}
    Api_ParseOp(refused,status)
    check_value("Unconfirmed rollback readback never signals or flushes",true,not status.renewing and not m.top.scene.sessionStale and m.registry.flushes=0)
    Api_ParseOp("{""returnCode"":""fixture_expired""}",status)
    check_value("Explicit expiry remains independent of failed rollback",true,status.renewing and m.top.scene.sessionStale and m.registry.flushes=0)
end sub


function FixtureReturnCodeType(value as Dynamic) as String
    kind = LCase(Type(value))
    ' Sólo valores enteros reales representan la variante de Type del Roku.
    ' El intérprete local no expone ese alias.
    if kind = "integer" or kind = "roint" then return "roInteger"
    return Type(value)
end function

sub CheckBoxedReturnCodes(scene as Object)
    boxed = CreateObject("roInt")
    boxed.SetInt(0)
    check_value("Boxed zero remains success code", "0", Api_ReadReturnCode({returnCode:boxed}))
    boxed.SetInt(17)
    check_value("Boxed nonzero remains exact error code", "17", Api_ReadReturnCode({returnCode:boxed}))
    m.registry.timestamp=invalid : m.registry.writes=0
    scene.sessionStale=false
    status={renewing:false}
    result=Api_ParseOp("{""returnCode"":0,""data"":{""resourceList"":[{""id"":""fixture""}]}}",status)
    check_value("Numeric success envelope returns catalog payload without renewal",true,result<>invalid and not status.renewing and not scene.sessionStale and m.registry.writes=0)
    result=Api_ParseOp("{""returnCode"":17,""data"":{}}",status)
    check_value("Numeric error envelope preserves owned recovery semantics",true,result=invalid and status.renewing and scene.sessionStale and m.registry.writes=1)
    result=Api_ParseOp("{""returnCode"":17}",status)
    check_value("Repeated numeric error cannot consume cooldown twice",true,result=invalid and m.registry.writes=1)
    for each value in [true,0.5,[],{}]
        check_value("Unrelated shapes remain rejected",invalid,Api_ReadReturnCode({returnCode:value}))
    end for
end sub
