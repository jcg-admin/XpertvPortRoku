function CurrentWatchScope() as Dynamic
    return m.scope
end function
function IsVodSection(id as String) as Boolean
    return id="vod" or id="home" or id="anime"
end function
function SafeStr(value as Dynamic) as String
    if value=invalid then return ""
    return value.ToStr()
end function
sub ApplyVodFilter(keepSelection as Boolean)
    m.items=m.rawItems
    m.gridState="ready"
    m.applied++
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub ArrangeCache()
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.NAV=[{id:"vod",vodCol:76177},{id:"vod",vodCol:76178},{id:"vod",vodCol:76180}]
    m.navIdx=0
    m.categories=[{tag:"Drama"},{tag:"Comedia"}]
    m.catIdx=0
    m.rawItems=[{contentId:"first",name:"Original"}]
    m.vodPage=1
    m.vodTotal=50
    m.itemTask=invalid
    m.applied=0
end sub
sub Main()
    m.failures=0
    ArrangeCache()
    firstKey=CurrentVodPageCacheKey()
    RememberVodPageCache(firstKey,100)
    m.rawItems[0].name="Changed outside cache"
    m.rawItems=[]
    check_value("Same verified column and genre restores known page", true, RestoreVodPageCache(101) and m.rawItems[0].name="Original" and m.vodPage=1 and m.vodTotal=50)
    if m.rawItems.Count()>0 then m.rawItems[0].name="Changed returned row"
    check_value("Restoring again does not share mutable rows", true, RestoreVodPageCache(102) and m.rawItems[0].name="Original")
    m.navIdx=1
    check_value("Series and movies with same nav identifier never share cache", false, RestoreVodPageCache(103))
    m.navIdx=0 : m.catIdx=1
    check_value("Different genre cannot reuse earlier page", false, RestoreVodPageCache(103))
    m.catIdx=0
    m.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    check_value("Different account cannot reuse same column and genre", false, RestoreVodPageCache(104))
    m.scope=invalid
    check_value("Unverified context never restores cache", false, RestoreVodPageCache(104))
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    check_value("Clock reversal cannot extend cached lifetime", false, RestoreVodPageCache(99))
    check_value("Expired cache cannot be restored", false, RestoreVodPageCache(221))
    m.rawItems=[{contentId:"new"}]
    m.vodPage=2
    m.vodTotal=invalid
    RememberVodPageCache(firstKey,230)
    check_value("Unknown total does not replace expired snapshot", false, RestoreVodPageCache(231))
    m.vodTotal=50
    RememberVodPageCache(firstKey,232)
    m.itemTask={id:"pending"}
    check_value("Cache hit must not consume an outstanding request owner", true, not RestoreVodPageCache(233) and m.itemTask.id="pending")
    m.itemTask=invalid
    for i=1 to 6
        m.categories[0].tag="tag-"+i.ToStr()
        RememberVodPageCache(CurrentVodPageCacheKey(),240+i)
    end for
    check_value("Snapshot count remains bounded", true, m.vodPageCache<>invalid and m.vodPageCache.Count()<=4)
    print "FAILURES=";m.failures
end sub
