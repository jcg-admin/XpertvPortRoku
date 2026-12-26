function SearchFixtureNode() as Dynamic
    return m.origin
end function
function SearchFixtureData() as String
    return m.data
end function
function SearchFixtureMatch(other as Object) as Boolean
    return m.key = other.key
end function
function Api_ParseOp(value as String) as Object
    m.parseCount += 1
    return {resourceResult:{resourceList:[{title:value}]}}
end function
function IsLocked(result as Object) as Boolean
    return false
end function
function Api_LicenseGone(code as String) as Boolean
    m.licenseChecks += 1
    return code = "fixture_renew"
end function
sub SetGridError(section as String, code as String)
    m.gridState = "error"
    m.errorCode = code
end sub
sub ApplyVodFilter(keepSelection as Boolean)
    m.items = m.rawItems
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ConfigureFixture(section as String)
    m.NAV = [{id:section}]
    m.navIdx = 0
    m.searchTask = {key:"new", IsSameNode:SearchFixtureMatch}
    m.rawItems = [{title:"Fila actual"}]
    m.items = m.rawItems
    m.gridIdx = 3
    m.gridState = "ready"
    m.parseCount = 0
    m.licenseChecks = 0
    m.errorCode = ""
end sub
function ResultEvent(origin as Object, data as String) as Object
    return {GetRoSGNode:SearchFixtureNode,GetData:SearchFixtureData,origin:origin,data:data}
end function
sub Main()
    m.failures = 0
    ConfigureFixture("search")
    oldTask = {key:"old"}
    OnSearchResp(ResultEvent(oldTask, "Anterior"))
    check_value("Retired response is not parsed", 0, m.parseCount)
    check_value("Retired response cannot overwrite current rows", "Fila actual", m.items[0].title)
    check_value("Retired response cannot move selection", 3, m.gridIdx)
    OnSearchErr(ResultEvent(oldTask, "fixture_renew"))
    check_value("Retired search cannot initiate license handling", 0, m.licenseChecks)

    ConfigureFixture("favs")
    OnSearchResp(ResultEvent(m.searchTask, "Búsqueda anterior"))
    check_value("Search results cannot overwrite Favorites", "Fila actual", m.items[0].title)
    OnSearchErr(ResultEvent(m.searchTask, "http_503"))
    check_value("Search errors cannot overwrite Favorites state", "ready", m.gridState)

    ConfigureFixture("search")
    current = m.searchTask
    OnSearchResp(ResultEvent(current, "Coincidencia"))
    check_value("Current search installs rows", "Coincidencia", m.items[0].title)
    check_value("Current search consumes owner", true, m.searchTask = invalid)
    OnSearchResp(ResultEvent(current, "Duplicado"))
    check_value("Duplicate response leaves current rows intact", "Coincidencia", m.items[0].title)
    OnSearchErr(ResultEvent(current, "http_503"))
    check_value("Late error after delivery is ignored", "ready", m.gridState)

    ConfigureFixture("search")
    OnSearchErr(ResultEvent(m.searchTask, "http_503"))
    check_value("Owned error still reports original code", "http_503", m.errorCode)
    check_value("Owned error consumes owner", true, m.searchTask = invalid)
    print "FAILURES=";m.failures
end sub
