' Ejercita la acción OK de la búsqueda real con resultados de códec desconocido.
function IsVodSection(id as String) as Boolean
    return id = "movies" or id = "series"
end function
function IsVodFilterContext() as Boolean
    return true
end function
function VodCodecForItem(item as Object) as String
    return SafeStr(item.codec)
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function
sub EnsureRowVisible()
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub RenderRail()
end sub
sub RenderCategories()
end sub
sub VodFilterPref_Save(value as String)
    m.savedFilter = value
end sub
function RequestMoreSearchResults() as Boolean
    m.pageRequests++
    return true
end function
sub Main()
    m.failures = 0
    m.NAV = [{id:"search"}]
    m.navIdx = 0
    m.navCursor = 0
    m.region = "grid"
    m.vodFilter = "only_h264"
    m.searchTypeFilter = "all"
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList"},{contentId:"series",_searchResultKind:"seriesList"}]
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.pageRequests = 0
    ApplyVodFilter(false)
    check_value("Unknown codecs are hidden by the saved strict filter", "empty", m.gridState)
    Select_()
    check_value("OK restores both result kinds without a new request", true, m.gridState = "ready" and m.items.Count() = 2 and m.pageRequests = 0)
    check_value("The filter is reset explicitly", "all", m.vodFilter)
    check_value("The reset preference is persisted", "all", m.savedFilter)

    m.pageRequests = 0
    m.vodFilter = "only_h264"
    m.searchTypeFilter = "series"
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList",codec:"H.264/AVC"}]
    m.items = []
    ApplyVodFilter(false)
    Select_()
    check_value("A type-only empty result does not clear the codec preference", "only_h264", m.vodFilter)
    check_value("A type-only empty result keeps the existing page action", 1, m.pageRequests)
    m.pageRequests = 0
    m.vodFilter = "hide_hevc"
    m.searchTypeFilter = "series"
    m.rawItems = [{contentId:"series",_searchResultKind:"seriesList",codec:"H.265/HEVC"}]
    ApplyVodFilter(false)
    Select_()
    check_value("OK restores HEVC for the selected type", true, m.gridState = "ready" and m.items.Count() = 1 and m.vodFilter = "all")
    check_value("Restoring a filtered result does not fetch another page", 0, m.pageRequests)
    m.vodFilter = "only_h264"
    m.rawItems = []
    ApplyVodFilter(false)
    check_value("An empty provider response is not a codec-filtered result", false, CanRecoverFilteredSearch())
    m.NAV = [{id:"movies"}]
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList"}]
    check_value("The search recovery action does not affect other screens", false, CanRecoverFilteredSearch())
    m.savedFilter = "untouched"
    RecoverFilteredSearch()
    check_value("Other screens cannot reset the global preference through search", true, m.vodFilter = "only_h264" and m.savedFilter = "untouched")
    m.NAV = [{id:"search"}]
    m.searchTypeFilter = "series"
    m.rawItems = [{contentId:"movie",_searchResultKind:"resourceList"}]
    ApplyVodFilter(false)
    RecoverFilteredSearch()
    check_value("An unmatched type cannot reset the global preference", true, m.vodFilter = "only_h264" and m.savedFilter = "untouched")
    print "FAILURES="; m.failures.ToStr()
end sub
