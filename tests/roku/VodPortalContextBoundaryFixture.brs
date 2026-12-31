' Dobles exclusivamente del registro, crypto no soportada y transporte.
function FixtureRegistry() as Dynamic
    return {raw:m.global.fixtureSessionJson,Exists:FixtureRegistryExists,Read:FixtureRegistryRead}
end function
function FixtureRegistryExists(key as String) as Boolean
    return m.raw <> ""
end function
function FixtureRegistryRead(key as String) as String
    return m.raw
end function
function FixtureReadAsciiFile(uri as String) as String
    if Left(uri,8)<>"libpkg:/" then return ""
    return "{""kv"":""synthetic"",""key"":""fixture-only""}"
end function
function v4a21_parseHex(raw as String) as Dynamic
    return ParseJson(raw)
end function
function Api_OpTask(op as String,args as Object) as Dynamic
    if op <> "filter" then return invalid
    task=CreateObject("roSGNode","FixturePortalTask")
    task.columnId=args.columnId : task.page=args.page : task.tag=args.tag
    return task
end function
function FixtureScene() as Dynamic
    ' El intérprete no admite GetScene; no simular un propietario de renovación.
    return invalid
end function
function v4a37(rc as String) as Boolean
    return false
end function
function v4a05(value as String,key as String) as String
    ' La rama de parseo posterior al descifrado, no la ejecución de crypto Roku.
    if value="fixture-cipher-ok" and key="fixture-only"
        return FormatJson({assetList:[{contentId:"cipher-row"}],totalSize:1})
    end if
    return ""
end function
