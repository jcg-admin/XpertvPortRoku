function SafeStr(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function
function v4a37(rc as String) as Boolean
    return false
end function
function Tern(c as Boolean, a as Dynamic, b as Dynamic) as Dynamic
    if c then return a
    return b
end function
function InjectFavCategory(cats as Object) as Object
    return cats
end function
sub RefreshFavCategoryLabel()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub LoadItemsForCurrentCategory()
    m.loads = m.loads + 1
end sub
sub SetGridError(section as String, errorText as Dynamic)
    m.errors = m.errors + 1
end sub
function NodeMatch(other as Object) as Boolean
    return m.id = other.id
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Dynamic
    return m.data
end function
sub Deliver(name as String, id as String)
    raw = ReadAsciiFile("pkg:/" + name + ".json")
    status = Val(ReadAsciiFile("pkg:/" + name + ".status"))
    ev = {node:{id:id}, data:raw, GetRoSGNode:EventNode, GetData:EventData}
    if status = 200
        OnCategoriesResp(ev)
    else
        ev.data = "HTTP " + status.ToStr()
        OnCategoriesError(ev)
    end if
end sub
sub Main()
    m.failures = 0
    m.loads = 0
    m.errors = 0
    m.NAV = [{id:"vivo"},{id:"vod"}]
    m.navIdx = 0
    m.catTask = {id:"reject-request",isSameNode:NodeMatch}
    m.catCache = {}
    m.categories = [{title:"prior"}]
    m.startupActive = false
    m.savedLiveCatIdx = 0
    m.columnsRetried = false
    m.favList = []
    Deliver("reject","reject-request")
    check_value("HTTP 403 sends error path despite success-shaped payload",1,m.errors)
    check_value("403 cannot overwrite catalogue","prior",m.categories[0].title)
    m.catTask = {id:"malformed-request",isSameNode:NodeMatch}
    Deliver("malformed","malformed-request")
    check_value("HTTP 200 malformed triggers parse error",2,m.errors)
    check_value("Malformed response cannot load items",0,m.loads)
    Deliver("reject","malformed-request")
    check_value("A second terminal event from the completed request is ignored",2,m.errors)
    m.catTask = {id:"valid-request",isSameNode:NodeMatch}
    Deliver("valid","malformed-request")
    check_value("Retired node cannot overwrite catalogue","prior",m.categories[0].title)
    check_value("Retired node cannot load items",0,m.loads)
    m.navIdx = 1
    Deliver("valid","valid-request")
    check_value("Non-live navigation rejects live categories","prior",m.categories[0].title)
    m.navIdx = 0
    Deliver("valid","valid-request")
    check_value("200 valid current node installs categories","new",m.categories[0].title)
    check_value("Catalogue cache is updated","new",m.catCache.vivo[0].title)
    check_value("Valid response causes one item load",1,m.loads)
    print "FAILURES="; m.failures
end sub
