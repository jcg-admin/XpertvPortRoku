function SceneForTest() as Object
    return m.scene
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function v4a37(code as String) as Boolean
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
    m.top = {getScene:SceneForTest, scene:{sessionStale:false}}
    expired = "{""returnCode"":""fixture_expired""}"
    normal = {renewing:false}
    Api_ParseOp(expired, normal)
    check_value("default behavior signals recognized session expiry", true, m.top.scene.sessionStale)
    check_value("default status exposes renewal in progress", true, normal.renewing)
    m.top.scene.sessionStale = false
    held = {renewing:false, allowRenew:false}
    Api_ParseOp(expired, held)
    check_value("retaken page may suppress a second renewal", false, m.top.scene.sessionStale)
    check_value("suppressed renewal is not reported as pending", false, held.renewing)
    eligible = {renewing:false, allowRenew:true}
    Api_ParseOp("{""returnCode"":""fixture_other""}", eligible)
    check_value("unclassified provider code does not request renewal", false, m.top.scene.sessionStale)
    parsed = Api_ParseOp("{""returnCode"":""0"",""data"":{""assetList"":[1]}}", held)
    check_value("valid catalog accepted regardless of renewal flag", "[1]", FormatJson(parsed.assetList))
    print "FAILURES=";m.failures
end sub
