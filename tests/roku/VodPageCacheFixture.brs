function v4a21() as Dynamic
    return {}
end function
function v4a21_activeKv() as String
    return m.catalogVersion
end function
function v4a25() as Dynamic
    return {portalCode:"provider"}
end function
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
    m.items=[]
    for each item in m.rawItems
        if item.contentId <> m.hiddenFocusId then m.items.Push(item)
    end for
    m.gridState="ready"
    if m.items.Count()>0 then EnsureRowVisible()
    m.applied++
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub ArrangeCache()
    m.catalogVersion="config-a"
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.NAV=[{id:"vod",vodCol:76177},{id:"vod",vodCol:76178},{id:"vod",vodCol:76180}]
    m.navIdx=0
    m.categories=[{tag:"Drama"},{tag:"Comedia"}]
    m.catIdx=0
    m.rawItems=[{contentId:"first",name:"Original"}]
    m.vodPage=1
    m.vodTotal=50
    m.vodLoadingMore=false
    m.seriesMode=false
    m.vodFilter="all"
    m.vodFailedPage=invalid
    m.vodPageRequestOwner=invalid
    m.applied=0
    m.parses=0
    m.retired=0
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
    RememberVodPageCache(firstKey,100)
    check_value("Expired cache cannot be restored", false, RestoreVodPageCache(221))
    m.rawItems=[{contentId:"new"}]
    m.vodPage=2
    m.vodTotal=invalid
    RememberVodPageCache(firstKey,230)
    check_value("Unknown total retains admitted rows and real next-page owner", true, RestoreVodPageCache(231) and m.rawItems.Count() = 1 and m.rawItems[0].contentId = "new" and m.vodPage = 2 and m.vodTotal = invalid)
    check_value("Restored unknown total does not automatically request a page", true,m.vodPageRequestOwner = invalid and m.vodLoadingMore = false)
    m.vodTotal=50
    RememberVodPageCache(firstKey,232)
    m.pendingVodPage=2
    m.vodPageRequestOwner={id:"pending"}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    check_value("Cache hit must not consume an outstanding request owner", true, not RestoreVodPageCache(233) and m.vodPageRequestOwner.id="pending")
    m.vodPageRequestOwner=invalid
    for i=1 to 6
        m.categories[0].tag="tag-"+i.ToStr()
        RememberVodPageCache(CurrentVodPageCacheKey(),240+i)
    end for
    check_value("Snapshot count remains bounded", true, m.vodPageCache<>invalid and m.vodPageCache.Count()<=4)
    ArrangeCache()
    now=CreateObject("roDateTime").AsSeconds()
    m.loads=0
    m.retired=0
    RememberVodPageCache(CurrentVodPageCacheKey(),now)
    m.rawItems=[]
    LoadItemsForCurrentCategory()
    check_value("Real category re-entry consumes cache without another request", true, m.loads=0 and m.rawItems.Count()=1 and m.vodPage=1)
    m.pendingVodPage = 2
    m.vodPageRequestOwner={id:"pending"}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    before=m.retired
    LoadItemsForCurrentCategory()
    check_value("Same pending context retains actual request owner on re-entry", true, m.vodPageRequestOwner.id="pending" and m.retired=before and m.loads=0)
    m.vodPageRequestOwner=invalid
    LoadItemsForCurrentCategory(false)
    check_value("Explicit retry bypasses fresh cache and requests page one", 1, m.loads)
    ArrangeCache()
    key = CurrentVodPageCacheKey()
    m.rawItems = [{contentId:"cached"}] : m.items = m.rawItems
    m.vodPage = 1 : m.vodTotal = invalid : m.gridIdx = 0 : m.rowOffset = 0
    RememberVodPageCache(key,500)
    m.pendingVodPage = 2
    m.vodLoadingMore = true : m.pendingVodPage = 2
    m.vodPageRequestOwner = {id:"owned",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,control:"RUN"}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    OnVodPageError({node:m.vodPageRequestOwner,GetRoSGNode:EventNode,GetData:EventData})
    m.rawItems = [] : m.items = []
    m.vodFailedPage = invalid
    check_value("Owned failed page is restored as explicit same-page retry", true,RestoreVodPageCache(501) and m.rawItems.Count() = 1 and m.vodFailedPage = 2 and m.vodPage = 1 and m.vodTotal = invalid)
    m.loads = 0
    check_value("Restored failure only loads when explicitly retried", true,RetryFailedVodPage() and m.loads = 1 and m.lastLoadedPage = 2)
    check_value("Failure metadata cannot refresh old cache lifetime", false,RestoreVodPageCache(621))
    ArrangeCache()
    key = CurrentVodPageCacheKey()
    m.rawItems = [{contentId:"cancelled"}] : m.items = m.rawItems
    m.vodPage = 1 : m.vodTotal = invalid : m.gridIdx = 0 : m.rowOffset = 0
    RememberVodPageCache(key,650)
    m.pendingVodPage = 2
    m.vodLoadingMore = true : m.pendingVodPage = 2
    retired = {id:"cancel",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,control:"RUN"}
    m.vodPageRequestOwner = retired
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    RetireCatalogItemTask()
    m.rawItems = [] : m.items = []
    check_value("Real cancellation retains prior bounded page and retry owner", true,retired.control = "STOP" and RestoreVodPageCache(651) and m.rawItems.Count() = 1 and m.vodFailedPage = 2 and m.vodTotal = invalid)
    ArrangeCache()
    key = CurrentVodPageCacheKey()
    m.rawItems = [{contentId:"cached"}] : m.items = m.rawItems
    m.vodPage = 1 : m.vodTotal = invalid : m.gridIdx = 0 : m.rowOffset = 0
    RememberVodPageCache(key,700)
    m.pendingVodPage = 2
    m.vodLoadingMore = true : m.pendingVodPage = 2
    m.vodPageRequestOwner = {id:"owned",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,control:"RUN"}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    OnVodPageResp({node:m.vodPageRequestOwner,GetRoSGNode:EventNode,GetData:EventData,payload:{assetList:[]}})
    m.rawItems = [] : m.items = []
    now = CreateObject("roDateTime").AsSeconds()
    check_value("Explicit empty response caches genuine exhaustion", true,RestoreVodPageCache(now) and m.vodPage = 2 and m.vodTotal = 1 and m.rawItems.Count() = 1 and m.vodFailedPage = invalid)
    ArrangeCache()
    m.rawItems = [{contentId:"old-shelf"}] : m.items = m.rawItems
    m.vodPage = 1 : m.vodTotal = invalid : m.gridIdx = 0 : m.rowOffset = 0
    m.loads = 0 : m.player = {visible:false}
    key = CurrentVodPageCacheKey()
    RememberVodPageCache(key,CreateObject("roDateTime").AsSeconds())
    m.vodLoadingMore = true : m.pendingVodPage = 2
    m.vodPageRequestOwner = {id:"old-category",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,control:"RUN"}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    ChooseCat(1)
    ChooseCat(0)
    check_value("Switching away and back restores unknown-total rows and exact retry without refetch", true,m.loads = 1 and m.rawItems.Count() = 1 and m.rawItems[0].contentId = "old-shelf" and m.vodFailedPage = 2 and m.vodTotal = invalid)
    ArrangeCache()
    currentKey=CurrentVodPageCacheKey()
    m.rawItems=[]
    for i=1 to 129
        m.rawItems.Push({contentId:i.ToStr()})
    end for
    m.vodTotal=200
    RememberVodPageCache(currentKey,300)
    check_value("Oversized page snapshot is not cached", false, RestoreVodPageCache(301))
    m.pendingVodPage = 2
    m.vodLoadingMore=true
    m.vodPageRequestOwner={id:"owned",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,detached:0}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    m.parses=0
    m.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    OnVodPageResp({node:{id:"retired"},GetRoSGNode:EventNode,GetData:EventData})
    check_value("Old scope response cannot parse or consume a current pointer", true, m.parses=0 and m.vodPageRequestOwner.id="owned")
    for each outcome in ["response","error"]
        ArrangeCache()
        m.pendingVodPage = 2
        m.vodLoadingMore=true : m.pendingVodPage=2 : m.vodPage=1
        old={id:"owned",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,detached:0}
        m.vodPageRequestOwner=old
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
        m.items=m.rawItems
        m.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
        if outcome="response"
            OnVodPageResp({node:old,GetRoSGNode:EventNode,GetData:EventData,payload:{assetList:[{contentId:"stale"}]}})
        else
            OnVodPageError({node:old,GetRoSGNode:EventNode,GetData:EventData})
        end if
        check_value("Terminal stale " + outcome + " releases exact owner and observers",true,m.vodPageRequestOwner=invalid and old.detached=2 and not m.vodLoadingMore and m.parses=0)
        check_value("Terminal stale " + outcome + " discards old view and exposes explicit retry",true,m.items.Count()=0 and m.rawItems.Count()=0 and m.vodPage=0 and m.pendingVodPage=invalid and m.gridState="error")
    end for
    ArrangeCache()
    m.rawItems=[]
    for i=1 to 8
        m.rawItems.Push({contentId:"focus-"+i.ToStr()})
    end for
    m.items=m.rawItems
    m.gridIdx=6
    m.rowOffset=2
    RememberVodPageCache(CurrentVodPageCacheKey(),400)
    RememberVodCacheFocus()
    m.rawItems=[]
    m.items=[]
    check_value("Exact focused title and bounded viewport restore", true, RestoreVodPageCache(401) and m.gridIdx=6 and m.rowOffset=2)
    check_value("Cached re-entry recognizes retained exact focus", true, HasCurrentVodCacheFocus())
    m.gridIdx=1
    m.rowOffset=99
    RememberVodCacheFocus()
    RestoreVodPageCache(402)
    check_value("Restored viewport clamps stale offset around focused row", true, m.gridIdx=1 and m.rowOffset=0)
    m.gridIdx=6
    m.rowOffset=2
    RememberVodCacheFocus()
    m.hiddenFocusId="focus-7"
    RestoreVodPageCache(403)
    check_value("Filtered-out focus falls back to first visible item", true, m.gridIdx=0 and m.rowOffset=0)
    m.hiddenFocusId=invalid
    RestoreVodPageCache(404)
    m.gridIdx=6
    m.rowOffset=2
    RememberVodCacheFocus()
    m.rawItems.Push({contentId:"focus-7"})
    RememberVodPageCache(CurrentVodPageCacheKey(),405)
    RestoreVodPageCache(406)
    check_value("Duplicate identity never restores ambiguous focus", true, m.gridIdx=0 and m.rowOffset=0)
    m.scope="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    check_value("Account transition cannot claim previous restored focus", false, HasCurrentVodCacheFocus())
    oldKey=m.vodCacheActiveKey
    beforeFocus=m.vodPageCache[oldKey].focusId
    m.gridIdx=1
    RememberVodCacheFocus()
    check_value("Foreign context cannot mutate prior cached focus", beforeFocus, m.vodPageCache[oldKey].focusId)
    m.scope="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.vodPageRequestOwner={id:"pending-focus"}
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
    RememberVodCacheFocus()
    check_value("Focus metadata does not replace an active request", "pending-focus", m.vodPageRequestOwner.id)
    ArrangeCache()
    key=CurrentVodPageCacheKey()
    m.rawItems=[{contentId:"private-page",name:"Visible",programType:"movie",type:"1",contentVersion:"version-2",url:"https://fixture.invalid/video.m3u8",license:{token:"private-marker"},posterUrl:"https://fixture.invalid/art.jpg"}]
    RememberVodPageCache(key,800)
    check_value("Page retention excludes playback and license payloads",true,Instr(1,FormatJson(m.vodPageCache[key]),"private-marker")=0 and Instr(1,FormatJson(m.vodPageCache[key]),"video.m3u8")=0)
    check_value("Allowed page presentation remains restorable",true,RestoreVodPageCache(801) and m.rawItems[0].contentId="private-page" and m.rawItems[0].programType="movie" and m.rawItems[0].type="1" and m.rawItems[0].contentVersion="version-2" and m.rawItems[0].name="Visible" and m.rawItems[0].posterUrl="https://fixture.invalid/art.jpg")
    m.rawItems=[{contentId:"foreign",name:"Foreign",_historyScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}]
    RememberVodPageCache(key,802)
    check_value("Contradictory scoped row cannot replace last valid page",true,RestoreVodPageCache(803) and m.rawItems[0].contentId="private-page")
    ArrangeCache()
    key=CurrentVodPageCacheKey()
    RememberVodPageCache(key,900)
    m.catalogVersion="config-b"
    check_value("A new provider configuration cannot restore prior presentation even with stable watch scope",false,RestoreVodPageCache(901))
    for each outcome in ["response","error"]
        ArrangeCache()
        m.pendingVodPage = 2
        m.vodLoadingMore=true : m.pendingVodPage=2
        owner={id:"owned",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,detached:0}
        m.vodPageRequestOwner=owner
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
        m.items=m.rawItems
        m.catalogVersion="config-b"
        if outcome="response"
            OnVodPageResp({node:owner,GetRoSGNode:EventNode,GetData:EventData,payload:{assetList:[{contentId:"stale"}]}})
        else
            OnVodPageError({node:owner,GetRoSGNode:EventNode,GetData:EventData})
        end if
        check_value("Changed technical configuration retires " + outcome + " before presentation",true,m.vodPageRequestOwner=invalid and owner.detached=2 and m.parses=0 and m.items.Count()=0 and m.vodPage=0 and m.gridState="error")
    end for
    for each outcome in ["complete","partial","invalid"]
        ArrangeCache()
        m.pendingVodPage = 2
        m.vodLoadingMore=true : m.pendingVodPage=2
        owner={id:"owned",IsSameNode:SamePageOwner,UnobserveField:UnobservePage,detached:0}
        m.vodPageRequestOwner=owner
    m.vodPageRequestOwner.ticket=CurrentVodPageIdentity(m.pendingVodPage)
        publishedRows=m.rawItems
        m.items=publishedRows
        incoming={assetList:[{contentId:"next"}],totalSize:2}
        if outcome="partial" then incoming.assetList.Push(false)
        if outcome="invalid" then incoming.assetList=[false]
        OnVodPageResp({node:owner,GetRoSGNode:EventNode,GetData:EventData,payload:incoming})
        check_value("Previously published list remains stable after " + outcome,true,publishedRows.Count()=1 and publishedRows[0].contentId="first")
        if outcome="complete"
            check_value("Complete page commits rows and cursor together",true,m.rawItems.Count()=2 and m.vodPage=2 and m.vodTotal=2 and m.vodFailedPage=invalid)
        else if outcome="partial"
            check_value("Partial page publishes valid rows but retains prior cursor and count",true,m.rawItems.Count()=2 and m.vodPage=1 and m.vodTotal=50 and m.vodFailedPage=2)
        else
            check_value("Rejected page does not publish data or advance cursor",true,m.rawItems.Count()=1 and m.vodPage=1 and m.vodTotal=50 and m.vodFailedPage=2)
        end if
    end for
    if IncludeIntegerCacheCases()
        ArrangeCache()
        m.vodPage=BoxCachePageNumber(1)
        m.vodTotal=BoxCachePageNumber(48)
        key=CurrentVodPageCacheKey()
        RememberVodPageCache(key,950)
        m.rawItems=[]
        check_value("Boxed page and total retain verified cache rows",true,RestoreVodPageCache(951) and m.rawItems.Count()=1 and m.vodPage=1 and m.vodTotal=48)
        MarkVodCacheRetry(key,BoxCachePageNumber(2))
        check_value("Boxed next page preserves exact retry on cache restoration",true,RestoreVodPageCache(952) and m.vodFailedPage=2)
        MarkVodCacheRetry(key,"2")
        check_value("Text cannot replace cached retry owner",true,RestoreVodPageCache(953) and m.vodFailedPage=2)
    end if
    print "FAILURES=";m.failures
end sub


function IsFavCat(cat as Object) as Boolean
    return false
end function
sub LoadVodPage(page as Integer)
    m.loads++
    m.lastLoadedPage = page
end sub

function SamePageOwner(other as Object) as Boolean
    return m.id=other.id
end function
function EventNode() as Object
    return m.node
end function
function EventData() as Dynamic
    if m.payload <> invalid then return m.payload
    return "timeout_11s"
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parses++
    return data
end function

function GRID_COLS() as Integer
    return 2
end function
function VisRows() as Integer
    return 2
end function
sub MaybeLoadMoreVod()
end sub

sub UnobservePage(field as String)
    if m.detached <> invalid then m.detached++
end sub
function Api_LicenseGone(detail as Dynamic) as Boolean
    return false
end function
sub SetGridError(scope as String,detail as Dynamic)
    m.gridState = "error"
end sub
function Tern(value as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if value then return yes
    return no
end function

function IsCatAdult(cat as Object) as Boolean
    return false
end function
sub RenderCategories()
end sub

function BoxCachePageNumber(value as Object) as Object
    return value
end function
