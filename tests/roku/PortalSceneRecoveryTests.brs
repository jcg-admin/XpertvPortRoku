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

function q9(values as Object, offset as Integer) as String
    return "renewal_fixture"
end function

function FixtureExists(key as String) as Boolean
    return m.timestamp <> invalid
end function

function FixtureRead(key as String) as String
    return m.timestamp
end function

function FixtureWrite(key as String, value as String) as Boolean
    m.timestamp = value
    m.writes = m.writes + 1
    return true
end function

function FixtureFlush() as Boolean
    return true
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
    check_value("Successful response still returns data", "[1]", FormatJson(result.items))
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
