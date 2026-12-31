function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
function THEME_ACCENT() as String
    return "active"
end function
function CurrentWatchScope() as Dynamic
    return m.scope
end function
function IsWatchScope(scope as Dynamic) as Boolean
    return scope <> invalid and scope <> ""
end function
function GetEventNode() as Dynamic
    return m.node
end function
function GetEventData() as Dynamic
    return m.data
end function
function SameDialog(node as Object) as Boolean
    return node.id = m.id
end function
function EventWith(node as Object, button as Integer) as Object
    return {node:node,data:button,GetRoSGNode:GetEventNode,GetData:GetEventData}
end function
sub Unobserve(field as String)
end sub
sub SetFocus(value as Boolean)
end sub
sub ClearLocalFavorites()
    stop
end sub
sub ClearLocalHistory()
    stop
end sub
sub Seed()
    m.catCache = {a:[1]}
    m.itemCache = {b:[2]}
    m.liveCatalogCacheStamps = {a:1}
    m.catCacheOrder = ["a"]
    m.itemCacheOrder = ["b"]
    m.vodPageCache = {movie:{id:1}}
    m.vodPageCacheOrder = ["movie"]
    m.vodCacheActiveKey = "movie"
    m.vodMetadataCache = [{id:2}]
    m.vodMetadataScope = "scope"
    m.searchSnapshot = {query:"test"}
    m.items = [{id:"current"}]
    m.categories = [{id:"category"}]
    m.favList = [{id:"favorite"}]
    m.vodDetailData = {id:"detail"}
    m.liveSessionChannelId = "live"
    m.registry = {history:"history",progress:10,preferences:"keep",session:"technical"}
    m.catTask = invalid
    m.itemTask = invalid
    m.searchTask = invalid
    m.vodDetailRequestOwner = invalid
    m.scope = "scope"
end sub
sub Main()
    m.failures = 0
    Seed()
    check_value("Foreign scope cannot mutate bounded cache", "unavailable",ClearTemporaryCatalogCache("other"))
    check_value("Foreign scope preserves all cache entries", true,m.catCache.Count()=1 and m.vodMetadataCache.Count()=1)
    for each field in ["catTask","itemTask","searchTask","vodDetailRequestOwner","vodPageRequestOwner","vodPageRetirementPending"]
        m[field]={control:"RUN"}
        check_value("Pending " + field + " denies cleanup without canceling current view",true,ClearTemporaryCatalogCache("scope")="busy" and m[field].control="RUN" and m.itemCache.Count()=1)
        m[field]=invalid
    end for
    check_value("Active scoped request clears only reusable snapshot containers", "cleared",ClearTemporaryCatalogCache("scope"))
    check_value("Live cache and LRU stamps/orders are gone",true,m.catCache.Count()=0 and m.itemCache.Count()=0 and m.liveCatalogCacheStamps=invalid and m.catCacheOrder.Count()=0 and m.itemCacheOrder.Count()=0)
    check_value("VOD page, detail/season and search cache are gone",true,m.vodPageCache=invalid and m.vodPageCacheOrder.Count()=0 and m.vodCacheActiveKey=invalid and m.vodMetadataCache=invalid and m.vodMetadataScope=invalid and m.searchSnapshot=invalid)
    check_value("Current displayed rows, category, detail, favorites and Live session remain",true,m.items[0].id="current" and m.categories[0].id="category" and m.vodDetailData.id="detail" and m.favList[0].id="favorite" and m.liveSessionChannelId="live")
    check_value("History, progress, preferences and provider session preserved",true,m.registry.history="history" and m.registry.progress=10 and m.registry.preferences="keep" and m.registry.session="technical")
    check_value("Repeated cleanup is safe", "cleared",ClearTemporaryCatalogCache("scope"))
    m.top = {visible:true,action:"",SetFocus:SetFocus,scene:{dialog:invalid},GetScene:FixtureCacheScene}
    m.categoryIdx = 4
    m.cacheClearScope = "scope"
    check_value("Confirmed request is consumed once by scene",true,TakeTemporaryCacheRequest()="scope" and TakeTemporaryCacheRequest()=invalid)
    m.cacheClearScope = "scope"
    m.top.visible = false
    check_value("Hidden overlay cannot dispatch stale confirmed request",true,TakeTemporaryCacheRequest()=invalid and m.cacheClearScope=invalid)
    m.top.visible = true
    m.cacheClearScope = "other"
    check_value("Context replacement retires confirmed request",true,TakeTemporaryCacheRequest()=invalid and m.cacheClearScope=invalid)
    dlg = {id:1,IsSameNode:SameDialog,UnobserveField:Unobserve}
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "temporaryCache"
    m.confirmScope = "scope"
    OnConfirmChoice(EventWith(dlg,0))
    check_value("Cancel closes dialog without authorizing cleanup",true,m.cacheClearScope=invalid and m.top.action="" and m.confirmDlg=invalid)
    m.confirmDlg = dlg
    m.top.scene.dialog = dlg
    m.confirmAction = "temporaryCache"
    m.confirmScope = "scope"
    OnConfirmChoice(EventWith({id:2,IsSameNode:SameDialog},1))
    check_value("Unrelated confirmation cannot authorize cleanup",true,m.cacheClearScope=invalid and m.confirmDlg<>invalid)
    OnConfirmChoice(EventWith(dlg,1))
    check_value("Current explicit confirmation dispatches scoped cleanup",true,m.cacheClearScope="scope" and m.top.action="temporaryCacheClear" and m.confirmDlg=invalid)
    m.cacheClearScope=invalid
    m.top.action=""
    m.confirmDlg=dlg
    m.top.scene.dialog = dlg
    m.confirmAction="temporaryCache"
    m.confirmScope="scope"
    m.scope="other"
    OnConfirmChoice(EventWith(dlg,1))
    check_value("Context change while confirmation open rejects action",true,m.cacheClearScope=invalid and m.top.action="")
    m.scope="scope"
    m.status = {}
    ShowTemporaryCacheResult("busy")
    check_value("Busy retains an honest message",true,Instr(1,m.status.text,"curso")>0 and Instr(1,m.status.text,"limpió")=0)
    ShowTemporaryCacheResult("cleared")
    check_value("Result identifies cleared snapshots, not disk bytes",true,Instr(1,m.status.text,"Caché")>0 and Instr(1,m.status.text,"MB")=0)
    m.categoryLabels=[] : m.categoryPanels=[] : m.categoryFrames=[] : m.categoryBgs=[]
    for i=0 to 7
        m.categoryLabels.Push({}) : m.categoryPanels.Push({}) : m.categoryFrames.Push({}) : m.categoryBgs.Push({})
    end for
    m.labels=[] : m.bgs=[] : m.actionFrames=[]
    for i=0 to 13
        m.labels.Push({}) : m.bgs.Push({}) : m.actionFrames.Push({})
    end for
    m.settingsInActions=false
    m.idx=13
    HighlightSettings()
    check_value("Storage offers only its real cache action with sidebar focus",true,m.labels[13].visible and not m.labels[12].visible and not m.actionFrames[13].visible and m.categoryFrames[4].visible)
    m.settingsInActions=true
    HighlightSettings()
    check_value("Storage action has its own exclusive rectangular focus",true,m.actionFrames[13].visible and not m.categoryFrames[4].visible and not m.actionFrames[12].visible)
    m.categoryIdx=0
    m.idx=12
    HighlightSettings()
    check_value("Resume action retains its own reproduction category",true,m.labels[12].visible and m.actionFrames[12].visible and not m.labels[13].visible)
    print "FAILURES=";m.failures
end sub

function FixtureCacheScene() as Object
    return m.scene
end function
