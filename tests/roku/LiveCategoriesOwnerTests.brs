function IsSameTask(other as Object) as Boolean
    return m.fixtureId = other.fixtureId
end function
function FixtureNode() as Object
    return m.sender
end function
function FixtureData() as String
    return "fixture"
end function
function Api_ParseOp(payload as String, status as Object) as Dynamic
    m.parsed = m.parsed + 1
    return {childColumnList:[{id:1}]}
end function
function Api_LicenseGone(payload as Dynamic) as Boolean
    m.licenseChecks = m.licenseChecks + 1
    return false
end function
sub SetGridError(op as String, payload as Dynamic)
    m.gridState = "failed"
end sub
function InjectFavCategory(cats as Object) as Object
    return cats
end function
function Tern(test as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if test then return yes
    return no
end function
function IsFavCat(cat as Object) as Boolean
    return false
end function
sub RefreshFavCategoryLabel()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub BeginLiveStartup()
end sub
sub LoadItemsForCurrentCategory()
    m.gridState = "ready"
end sub
sub Main()
    m.failures = 0
    m.parsed = 0
    m.licenseChecks = 0
    m.navIdx = 0
    m.NAV = [{id:"vivo"}]
    m.catCache = {}
    m.savedLiveCatIdx = 0
    m.startupActive = false
    m.favList = []
    task = {fixtureId:1, IsSameNode:IsSameTask}
    current = {sender:task, GetRoSGNode:FixtureNode, GetData:FixtureData}
    m.catTask = task
    OnCategoriesResp(current)
    check_value("Current category success renders and retires", true, m.gridState = "ready" and m.catTask = invalid)
    OnCategoriesError(current)
    check_value("Queued error cannot replace already available categories", "ready", m.gridState)
    OnCategoriesResp(current)
    check_value("Duplicate success cannot parse again", 1, m.parsed)
    m.catTask = task
    m.licenseChecks = 0
    OnCategoriesError(current)
    OnCategoriesError(current)
    check_value("Current failure reports once and retires", true, m.licenseChecks = 1 and m.catTask = invalid)
    print "FAILURES=";m.failures
end sub
